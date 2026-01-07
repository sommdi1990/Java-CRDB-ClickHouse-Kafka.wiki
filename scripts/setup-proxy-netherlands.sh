#!/bin/bash
# اسکریپت تنظیمات Proxy و Registry روی سرور هلند
# Usage: ./setup-proxy-netherlands.sh

set -e

REGISTRY_IP="127.0.0.1"  # localhost چون از SSH tunnel استفاده می‌کنیم
REGISTRY_PORT="5000"
PROXY_SOCKS="127.0.0.1:1080"

echo "=========================================="
echo "تنظیمات Proxy و Registry روی سرور هلند"
echo "=========================================="

# 1. نصب proxychains
echo "[1/8] نصب proxychains..."
if command -v apt-get &> /dev/null; then
  sudo apt-get update
  sudo apt-get install -y proxychains4
elif command -v dnf &> /dev/null; then
  sudo dnf install -y proxychains-ng
fi

# تنظیمات proxychains
sudo cp /etc/proxychains.conf /etc/proxychains.conf.bak
cat <<EOF | sudo tee -a /etc/proxychains.conf
# SOCKS5 Proxy
socks5 ${PROXY_SOCKS}
EOF
echo "✓ proxychains تنظیم شد"

# 2. تنظیمات Docker Registry
echo "[2/8] تنظیمات Docker Registry..."
sudo mkdir -p /etc/docker
cat <<EOF | sudo tee /etc/docker/daemon.json
{
  "insecure-registries": ["127.0.0.1:${REGISTRY_PORT}"],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF

sudo systemctl restart docker
echo "✓ Docker Registry تنظیمات اعمال شد"

# 3. راه‌اندازی Docker Registry (روی localhost)
echo "[3/8] راه‌اندازی Docker Registry..."
sudo mkdir -p /opt/registry/data

# Stop existing registry if running
docker stop registry 2>/dev/null || true
docker rm registry 2>/dev/null || true

# Pull registry image با proxychains
proxychains docker pull registry:2

docker run -d \
  --name registry \
  --restart=always \
  -p 127.0.0.1:${REGISTRY_PORT}:5000 \
  -v /opt/registry/data:/var/lib/registry \
  -e REGISTRY_STORAGE_FILESYSTEM_ROOTDIRECTORY=/var/lib/registry \
  -e REGISTRY_HTTP_ADDR=0.0.0.0:5000 \
  registry:2

sleep 5
docker ps | grep registry
echo "✓ Docker Registry راه‌اندازی شد (فقط روی localhost)"

# 4. تست Registry
echo "[4/8] تست Registry..."
proxychains docker pull alpine:latest
docker tag alpine:latest 127.0.0.1:${REGISTRY_PORT}/alpine:latest
docker push 127.0.0.1:${REGISTRY_PORT}/alpine:latest
echo "✓ Registry تست شد"

# 5. ایجاد اسکریپت دانلود Images
echo "[5/8] ایجاد اسکریپت دانلود Images..."
sudo mkdir -p /opt/registry/scripts

cat <<'SCRIPT_EOF' > /opt/registry/scripts/download-image.sh
#!/bin/bash
# Usage: ./download-image.sh <source-image> [target-name]

REGISTRY="141.11.25.11:5000"
PROXY="http://127.0.0.1:8123"

SOURCE_IMAGE=$1
TARGET_NAME=${2:-$(echo $SOURCE_IMAGE | sed 's|.*/||')}

if [ -z "$SOURCE_IMAGE" ]; then
  echo "Usage: $0 <source-image> [target-name]"
  exit 1
fi

export HTTP_PROXY=$PROXY
export HTTPS_PROXY=$PROXY

echo "Pulling $SOURCE_IMAGE..."
docker pull $SOURCE_IMAGE

TARGET_IMAGE="${REGISTRY}/${TARGET_NAME}"
echo "Tagging as $TARGET_IMAGE..."
docker tag $SOURCE_IMAGE $TARGET_IMAGE

echo "Pushing $TARGET_IMAGE..."
docker push $TARGET_IMAGE

echo "✓ Image available at: $TARGET_IMAGE"
SCRIPT_EOF

chmod +x /opt/registry/scripts/download-image.sh
echo "✓ اسکریپت دانلود ایجاد شد"

# 6. دانلود Calico Images
echo "[6/8] دانلود Calico Images..."

CALICO_IMAGES=(
  "docker.io/calico/cni:v3.26.1"
  "docker.io/calico/node:v3.26.1"
  "docker.io/calico/kube-controllers:v3.26.1"
  "docker.io/calico/pod2daemon-flexvol:v3.26.1"
  "quay.io/tigera/operator:v1.32.0"
  "docker.io/calico/typha:v3.26.1"
)

for IMAGE in "${CALICO_IMAGES[@]}"; do
  echo "Processing: $IMAGE"
  IMAGE_NAME=$(echo $IMAGE | sed 's|.*/||' | cut -d: -f1)
  IMAGE_TAG=$(echo $IMAGE | cut -d: -f2)
  REPO_NAME=$(echo $IMAGE | awk -F'/' '{print $(NF-1)}')
  
  proxychains docker pull $IMAGE || echo "Warning: Failed to pull $IMAGE"
  
  if [[ $IMAGE == quay.io/* ]]; then
    NEW_TAG="127.0.0.1:${REGISTRY_PORT}/tigera/${REPO_NAME}-${IMAGE_NAME}:${IMAGE_TAG}"
  else
    NEW_TAG="127.0.0.1:${REGISTRY_PORT}/calico/${REPO_NAME}-${IMAGE_NAME}:${IMAGE_TAG}"
  fi
  
  docker tag $IMAGE $NEW_TAG
  docker push $NEW_TAG
  echo "✓ $NEW_TAG"
done

# 7. دانلود و ویرایش Manifests
echo "[7/8] دانلود Calico Manifests..."
mkdir -p /opt/registry/manifests/calico
cd /opt/registry/manifests/calico

proxychains curl -o tigera-operator.yaml \
  https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/tigera-operator.yaml

proxychains curl -o custom-resources.yaml \
  https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/custom-resources.yaml

# ویرایش manifests (استفاده از localhost:5000)
sed -i "s|docker.io/calico/|127.0.0.1:${REGISTRY_PORT}/calico/|g" tigera-operator.yaml
sed -i "s|quay.io/tigera/|127.0.0.1:${REGISTRY_PORT}/tigera/|g" tigera-operator.yaml
sed -i "s|docker.io/calico/|127.0.0.1:${REGISTRY_PORT}/calico/|g" custom-resources.yaml

echo "✓ Calico manifests آماده است"

# 8. راه‌اندازی HTTP Server برای Manifests (اختیاری)
echo "[8/8] راه‌اندازی HTTP Server برای Manifests..."
cd /opt/registry/manifests/calico
nohup python3 -m http.server 8080 > /tmp/manifests-server.log 2>&1 &
echo "✓ HTTP Server راه‌اندازی شد (پورت 8080 روی localhost)"
echo "✓ Calico setup کامل شد"

echo ""
echo "=========================================="
echo "تنظیمات کامل شد!"
echo "=========================================="
echo "Registry: http://127.0.0.1:${REGISTRY_PORT} (فقط روی localhost)"
echo "Manifests: /opt/registry/manifests/calico/"
echo "Scripts: /opt/registry/scripts/"
echo ""
echo "⚠ مهم: Registry فقط روی localhost در دسترس است"
echo "برای دسترسی از Nodes، باید SSH tunnel راه‌اندازی کنید:"
echo "  روی هر Node: ./setup-ssh-tunnel.sh"
echo ""
echo "برای دسترسی به manifests از Master Node:"
echo "  scp -P 111 user@141.11.25.11:/opt/registry/manifests/calico/*.yaml ~/calico-setup/"
echo ""

