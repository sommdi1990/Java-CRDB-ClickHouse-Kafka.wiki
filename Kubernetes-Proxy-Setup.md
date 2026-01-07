# راهنمای تنظیمات Proxy و Repository موقت برای Kubernetes

<div align="right">

[← بازگشت به صفحه اصلی](Home) | [راهنمای Kubernetes](Kubernetes-Implementation-Guide)

</div>

---

## فهرست مطالب

1. [پیش‌نیازها](#1-پیشنیازها)
2. [تنظیمات Proxy روی سرور هلند](#2-تنظیمات-proxy-روی-سرور-هلند)
3. [تنظیمات Proxy برای containerd](#3-تنظیمات-proxy-برای-containerd)
4. [تنظیمات Proxy برای kubectl](#4-تنظیمات-proxy-برای-kubectl)
5. [راه‌اندازی Docker Registry روی سرور هلند](#5-راهاندازی-docker-registry-روی-سرور-هلند)
6. [دانلود و Push کردن Calico Images](#6-دانلود-و-push-کردن-calico-images)
7. [نصب Calico با استفاده از Registry محلی](#7-نصب-calico-با-استفاده-از-registry-محلی)
8. [راه‌حل دائمی برای آینده](#8-راهحل-دائمی-برای-آینده)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. پیش‌نیازها

### 1.1. اطلاعات سرور هلند

- **IP**: 141.11.25.11
- **SSH Port**: 111 (تنها پورت باز)
- **Proxy SOCKS5**: 127.0.0.1:1080 (روی سرور هلند)
- **نکته مهم**: فقط پورت SSH (111) باز است. Registry از طریق SSH port forwarding در دسترس خواهد بود.

### 1.2. نرم‌افزارهای مورد نیاز روی سرور هلند

- Docker
- Docker Registry (روی localhost)
- curl, wget
- git
- proxychains (برای استفاده از SOCKS5 proxy)

### 1.3. نرم‌افزارهای مورد نیاز روی سرور ایران (Nodes)

- SSH client
- kubectl (روی Master Node)
- containerd (روی همه Nodes)

---

## 2. تنظیمات Proxy روی سرور هلند

### 2.1. بررسی وضعیت SOCKS5 Proxy

```bash
# روی سرور هلند (141.11.25.11)
# بررسی وضعیت SOCKS5 proxy
ps aux | grep -E "socks|1080" | grep -v grep
netstat -tlnp | grep 1080

# تست SOCKS5 proxy
curl --socks5 127.0.0.1:1080 https://www.google.com
```

### 2.2. تنظیمات Docker برای استفاده از SOCKS5 Proxy

**مهم**: Docker به طور مستقیم از SOCKS5 پشتیبانی نمی‌کند. باید از proxychains استفاده کنیم.

```bash
# روی سرور هلند
# نصب proxychains (اگر نصب نیست)
# برای Ubuntu/Debian:
sudo apt-get update
sudo apt-get install -y proxychains4

# برای Rocky Linux/RHEL:
sudo dnf install -y proxychains-ng

# تنظیمات proxychains
sudo cp /etc/proxychains.conf /etc/proxychains.conf.bak

# اضافه کردن SOCKS5 proxy به proxychains
cat <<EOF | sudo tee -a /etc/proxychains.conf
# SOCKS5 Proxy
socks5 127.0.0.1 1080
EOF
```

### 2.3. تنظیمات Docker Registry (روی localhost)

```bash
# روی سرور هلند
# Registry را روی localhost راه‌اندازی می‌کنیم (نه روی IP عمومی)
sudo mkdir -p /opt/registry/data

# راه‌اندازی Registry روی localhost:5000
docker run -d \
  --name registry \
  --restart=always \
  -p 127.0.0.1:5000:5000 \
  -v /opt/registry/data:/var/lib/registry \
  -e REGISTRY_STORAGE_FILESYSTEM_ROOTDIRECTORY=/var/lib/registry \
  -e REGISTRY_HTTP_ADDR=0.0.0.0:5000 \
  registry:2

# بررسی وضعیت
docker ps | grep registry
curl http://127.0.0.1:5000/v2/
```

**نکته**: Registry فقط روی localhost در دسترس است. از طریق SSH port forwarding به Nodes دسترسی می‌دهیم.

---

## 3. راه‌اندازی SSH Port Forwarding برای دسترسی به Registry

### 3.1. ایجاد SSH Tunnel از سرور ایران به سرور هلند

**روش 1: Port Forwarding موقت (برای تست)**

```bash
# روی سرور ایران (Master Node یا هر Node)
# ایجاد SSH tunnel برای دسترسی به Registry
ssh -f -N -L 5000:127.0.0.1:5000 -p 111 user@141.11.25.11

# بررسی وضعیت
netstat -tlnp | grep 5000
curl http://127.0.0.1:5000/v2/
```

**روش 2: Port Forwarding دائمی با autossh (توصیه می‌شود)**

```bash
# روی سرور ایران
# نصب autossh
sudo apt-get install -y autossh  # Ubuntu/Debian
# یا
sudo dnf install -y autossh      # Rocky Linux/RHEL

# ایجاد SSH key (اگر ندارید)
ssh-keygen -t rsa -b 4096 -f ~/.ssh/netherlands_key -N ""

# کپی کردن public key به سرور هلند
ssh-copy-id -i ~/.ssh/netherlands_key.pub -p 111 user@141.11.25.11

# ایجاد systemd service برای autossh
sudo mkdir -p /etc/systemd/system

cat <<EOF | sudo tee /etc/systemd/system/registry-tunnel.service
[Unit]
Description=SSH Tunnel to Netherlands Registry
After=network.target

[Service]
Type=simple
User=$(whoami)
ExecStart=/usr/bin/autossh -M 0 -f -N -o "ServerAliveInterval 60" -o "ServerAliveCountMax 3" -L 5000:127.0.0.1:5000 -p 111 user@141.11.25.11
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# فعال‌سازی و راه‌اندازی
sudo systemctl daemon-reload
sudo systemctl enable registry-tunnel.service
sudo systemctl start registry-tunnel.service
sudo systemctl status registry-tunnel.service
```

### 3.2. راه‌اندازی SSH Tunnel روی همه Nodes

```bash
# روی هر Node (Master و Worker)
# کپی کردن اسکریپت setup-ssh-tunnel.sh
# اجرای اسکریپت
chmod +x setup-ssh-tunnel.sh
./setup-ssh-tunnel.sh
```

---

## 4. تنظیمات Proxy برای containerd

### 4.1. تنظیمات containerd روی Master و Worker Nodes

**مهم**: Registry از طریق SSH tunnel روی localhost:5000 در دسترس است.

```bash
# روی همه Nodes (k8s-master, k8s-worker1, k8s-worker2, k8s-management)
# ابتدا SSH tunnel را راه‌اندازی کنید (بخش 3)

# تنظیمات containerd config.toml برای استفاده از Registry محلی
sudo mkdir -p /etc/containerd

# اگر config.toml وجود ندارد، ایجاد کنید
if [ ! -f /etc/containerd/config.toml ]; then
    containerd config default | sudo tee /etc/containerd/config.toml
fi

# اضافه کردن registry محلی به config.toml (localhost:5000 از طریق SSH tunnel)
sudo sed -i '/\[plugins."io.containerd.grpc.v1.cri".registry.mirrors\]/a\  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."127.0.0.1:5000"]\n    endpoint = ["http://127.0.0.1:5000"]' /etc/containerd/config.toml

# اضافه کردن تنظیمات insecure registry
sudo sed -i '/\[plugins."io.containerd.grpc.v1.cri".registry.configs\]/a\  [plugins."io.containerd.grpc.v1.cri".registry.configs."127.0.0.1:5000".tls]\n    insecure_skip_verify = true' /etc/containerd/config.toml

# برای pull کردن images از اینترنت، از proxychains استفاده می‌کنیم
# containerd به طور مستقیم از SOCKS5 پشتیبانی نمی‌کند
# راه‌حل: استفاده از registry محلی که images را از اینترنت pull می‌کند

# Restart containerd
sudo systemctl daemon-reload
sudo systemctl restart containerd
```

### 4.2. بررسی تنظیمات containerd

```bash
# روی همه Nodes
sudo systemctl status containerd
sudo containerd config dump | grep -A 10 registry

# تست pull از registry محلی (از طریق SSH tunnel)
sudo crictl pull 127.0.0.1:5000/alpine:latest
```

---

## 5. تنظیمات Proxy برای kubectl

### 5.1. تنظیمات Proxy برای kubectl با استفاده از proxychains

**مهم**: kubectl نیاز به دسترسی به اینترنت برای دانلود manifests دارد. از proxychains استفاده می‌کنیم.

```bash
# روی Master Node و Management Node
# نصب proxychains (اگر نصب نیست)
sudo apt-get update && sudo apt-get install -y proxychains4  # Ubuntu/Debian
# یا
sudo dnf install -y proxychains-ng  # Rocky Linux/RHEL

# تنظیمات proxychains
sudo cp /etc/proxychains.conf /etc/proxychains.conf.bak

# اضافه کردن SOCKS5 proxy به proxychains
cat <<EOF | sudo tee -a /etc/proxychains.conf
# SOCKS5 Proxy برای دسترسی به اینترنت از طریق سرور هلند
socks5 141.11.25.11 1080
EOF

# استفاده از proxychains با kubectl
# برای دانلود manifests:
proxychains kubectl apply -f https://raw.githubusercontent.com/...
```

### 5.2. استفاده از Manifests محلی (توصیه می‌شود)

به جای دانلود مستقیم، manifests را از سرور هلند دانلود کنید:

```bash
# روی Master Node
# دانلود manifests از سرور هلند (از طریق SSH)
scp -P 111 user@141.11.25.11:/opt/registry/manifests/calico/*.yaml ~/calico-setup/

# یا استفاده از HTTP server روی سرور هلند (از طریق SSH tunnel)
# ابتدا SSH tunnel برای port 8080 ایجاد کنید:
ssh -f -N -L 8080:127.0.0.1:8080 -p 111 user@141.11.25.11

# سپس دانلود کنید:
curl http://127.0.0.1:8080/tigera-operator.yaml
```

### 4.3. تست اتصال kubectl با Proxy

```bash
# روی Master Node
# تست بدون proxy
kubectl get nodes

# تست با proxy (اگر environment variables تنظیم شده)
export HTTP_PROXY=http://141.11.25.11:8123
export HTTPS_PROXY=http://141.11.25.11:8123
kubectl get nodes
```

---

## 6. راه‌اندازی Docker Registry روی سرور هلند (تکمیل شده در بخش 2)

### 5.1. نصب و راه‌اندازی Docker Registry

```bash
# روی سرور هلند (141.11.25.11)
# Pull کردن Docker Registry image
docker pull registry:2

# ایجاد دایرکتوری برای storage
sudo mkdir -p /opt/registry/data

# اجرای Docker Registry
docker run -d \
  --name registry \
  --restart=always \
  -p 5000:5000 \
  -v /opt/registry/data:/var/lib/registry \
  -e REGISTRY_STORAGE_FILESYSTEM_ROOTDIRECTORY=/var/lib/registry \
  -e REGISTRY_HTTP_ADDR=0.0.0.0:5000 \
  registry:2

# بررسی وضعیت
docker ps | grep registry
docker logs registry
```

### 5.2. تنظیمات Firewall (اگر فعال است)

```bash
# روی سرور هلند
# برای UFW
sudo ufw allow 5000/tcp

# برای firewalld (Rocky Linux)
sudo firewall-cmd --permanent --add-port=5000/tcp
sudo firewall-cmd --reload
```

### 5.3. تست Registry

```bash
# روی سرور هلند
# Pull کردن یک image تست
docker pull alpine:latest

# Tag کردن برای registry محلی
docker tag alpine:latest 141.11.25.11:5000/alpine:latest

# Push کردن به registry محلی
docker push 141.11.25.11:5000/alpine:latest

# Pull کردن از registry محلی
docker pull 141.11.25.11:5000/alpine:latest
```

---

## 7. دانلود و Push کردن Calico Images

### 7.1. شناسایی Images مورد نیاز Calico

```bash
# روی سرور هلند
# دانلود Calico manifests با استفاده از proxychains
mkdir -p /tmp/calico-setup
cd /tmp/calico-setup

# دانلود manifests با استفاده از proxychains
proxychains curl -o tigera-operator.yaml \
  https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/tigera-operator.yaml

proxychains curl -o custom-resources.yaml \
  https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/custom-resources.yaml

# استخراج لیست images از manifests
grep -r "image:" tigera-operator.yaml custom-resources.yaml | grep -v "#" | awk '{print $2}' | sort -u > calico-images.txt

cat calico-images.txt
```

### 7.2. اسکریپت برای دانلود و Push کردن Images

```bash
# روی سرور هلند
# ایجاد اسکریپت
cat <<'EOF' > /opt/registry/download-calico-images.sh
#!/bin/bash

# تنظیمات
REGISTRY="127.0.0.1:5000"  # localhost چون از SSH tunnel استفاده می‌کنیم

# لیست images Calico (نسخه 3.26.1)
IMAGES=(
  "docker.io/calico/cni:v3.26.1"
  "docker.io/calico/node:v3.26.1"
  "docker.io/calico/kube-controllers:v3.26.1"
  "docker.io/calico/pod2daemon-flexvol:v3.26.1"
  "quay.io/tigera/operator:v1.32.0"
  "docker.io/calico/typha:v3.26.1"
)

echo "Starting download and push process..."

for IMAGE in "${IMAGES[@]}"; do
  echo "Processing: $IMAGE"
  
  # Extract image name and tag
  IMAGE_NAME=$(echo $IMAGE | sed 's|.*/||' | cut -d: -f1)
  IMAGE_TAG=$(echo $IMAGE | cut -d: -f2)
  REPO_NAME=$(echo $IMAGE | awk -F'/' '{print $(NF-1)}')
  
  # Pull image با استفاده از proxychains
  echo "  Pulling $IMAGE..."
  proxychains docker pull $IMAGE
  
  # Tag for local registry
  if [[ $IMAGE == quay.io/* ]]; then
    NEW_TAG="${REGISTRY}/tigera/${REPO_NAME}-${IMAGE_NAME}:${IMAGE_TAG}"
  else
    NEW_TAG="${REGISTRY}/calico/${REPO_NAME}-${IMAGE_NAME}:${IMAGE_TAG}"
  fi
  echo "  Tagging as $NEW_TAG..."
  docker tag $IMAGE $NEW_TAG
  
  # Push to local registry
  echo "  Pushing $NEW_TAG..."
  docker push $NEW_TAG
  
  echo "  ✓ Done: $NEW_TAG"
  echo ""
done

echo "All images downloaded and pushed successfully!"
EOF

chmod +x /opt/registry/download-calico-images.sh

# اجرای اسکریپت
/opt/registry/download-calico-images.sh
```

### 7.3. دانلود دستی Images (اگر اسکریپت کار نکرد)

```bash
# روی سرور هلند
# دانلود Calico images با استفاده از proxychains
proxychains docker pull docker.io/calico/cni:v3.26.1
proxychains docker pull docker.io/calico/node:v3.26.1
proxychains docker pull docker.io/calico/kube-controllers:v3.26.1
proxychains docker pull docker.io/calico/pod2daemon-flexvol:v3.26.1
proxychains docker pull quay.io/tigera/operator:v1.32.0
proxychains docker pull docker.io/calico/typha:v3.26.1

# Tag و Push (استفاده از localhost:5000)
docker tag docker.io/calico/cni:v3.26.1 127.0.0.1:5000/calico/cni:v3.26.1
docker tag docker.io/calico/node:v3.26.1 127.0.0.1:5000/calico/node:v3.26.1
docker tag docker.io/calico/kube-controllers:v3.26.1 127.0.0.1:5000/calico/kube-controllers:v3.26.1
docker tag docker.io/calico/pod2daemon-flexvol:v3.26.1 127.0.0.1:5000/calico/pod2daemon-flexvol:v3.26.1
docker tag quay.io/tigera/operator:v1.32.0 127.0.0.1:5000/tigera/operator:v1.32.0
docker tag docker.io/calico/typha:v3.26.1 127.0.0.1:5000/calico/typha:v3.26.1

# Push
docker push 127.0.0.1:5000/calico/cni:v3.26.1
docker push 127.0.0.1:5000/calico/node:v3.26.1
docker push 127.0.0.1:5000/calico/kube-controllers:v3.26.1
docker push 127.0.0.1:5000/calico/pod2daemon-flexvol:v3.26.1
docker push 127.0.0.1:5000/tigera/operator:v1.32.0
docker push 127.0.0.1:5000/calico/typha:v3.26.1
```

### 7.4. دانلود و ویرایش Manifests

```bash
# روی سرور هلند
cd /tmp/calico-setup

# دانلود manifests با استفاده از proxychains
proxychains curl -o tigera-operator.yaml \
  https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/tigera-operator.yaml

proxychains curl -o custom-resources.yaml \
  https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/custom-resources.yaml

# ویرایش manifests برای استفاده از registry محلی (localhost:5000)
# جایگزینی image URLs
sed -i 's|docker.io/calico/|127.0.0.1:5000/calico/|g' tigera-operator.yaml
sed -i 's|quay.io/tigera/|127.0.0.1:5000/tigera/|g' tigera-operator.yaml
sed -i 's|docker.io/calico/|127.0.0.1:5000/calico/|g' custom-resources.yaml

# کپی کردن manifests به یک مکان دائمی
sudo mkdir -p /opt/registry/manifests/calico
sudo cp tigera-operator.yaml /opt/registry/manifests/calico/
sudo cp custom-resources.yaml /opt/registry/manifests/calico/
```

---

## 8. نصب Calico با استفاده از Registry محلی

### 8.1. کپی کردن Manifests به Master Node

```bash
# روی Master Node
# دانلود manifests از سرور هلند با استفاده از SCP
mkdir -p ~/calico-setup
cd ~/calico-setup

# کپی از سرور هلند
scp -P 111 user@141.11.25.11:/opt/registry/manifests/calico/*.yaml .

# یا استفاده از SSH tunnel + HTTP server
# ابتدا روی سرور هلند HTTP server را راه‌اندازی کنید:
# cd /opt/registry/manifests/calico
# python3 -m http.server 8080 &

# سپس روی Master Node SSH tunnel ایجاد کنید:
# ssh -f -N -L 8080:127.0.0.1:8080 -p 111 user@141.11.25.11

# و دانلود کنید:
# curl -o tigera-operator.yaml http://127.0.0.1:8080/tigera-operator.yaml
# curl -o custom-resources.yaml http://127.0.0.1:8080/custom-resources.yaml
```

### 8.2. نصب Calico Operator

```bash
# روی Master Node
cd ~/calico-setup

# بررسی manifests قبل از اعمال
cat tigera-operator.yaml | grep -i image

# اعمال manifests
kubectl create -f tigera-operator.yaml

# بررسی وضعیت
kubectl get pods -n tigera-operator-system
```

### 8.3. نصب Calico Custom Resources

```bash
# روی Master Node
cd ~/calico-setup

# بررسی custom-resources.yaml
cat custom-resources.yaml

# اعمال custom resources
kubectl create -f custom-resources.yaml

# بررسی وضعیت
kubectl get pods -n calico-system
kubectl get nodes
```

### 8.4. بررسی نصب Calico

```bash
# روی Master Node
# بررسی pods
kubectl get pods -n calico-system
kubectl get pods -n tigera-operator-system

# بررسی nodes
kubectl get nodes

# بررسی Calico pods
kubectl get pods -n calico-system -o wide

# بررسی logs در صورت مشکل
kubectl logs -n calico-system -l k8s-app=calico-node
```

---

## 9. راه‌حل دائمی برای آینده

### 8.1. اسکریپت خودکار برای دانلود Images جدید

```bash
# روی سرور هلند
cat <<'EOF' > /opt/registry/download-image.sh
#!/bin/bash

# Usage: ./download-image.sh <source-image> [target-name]
# Example: ./download-image.sh docker.io/nginx:latest nginx:latest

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
EOF

chmod +x /opt/registry/download-image.sh
```

### 8.2. راه‌اندازی Harbor (راه‌حل Enterprise)

```bash
# روی سرور هلند
# Harbor یک Docker Registry enterprise-grade است
# با UI و features بیشتر

# دانلود Harbor installer
cd /tmp
curl --proxy http://127.0.0.1:8123 \
  -o harbor-offline-installer.tgz \
  https://github.com/goharbor/harbor/releases/download/v2.9.0/harbor-offline-installer-v2.9.0.tgz

tar xvf harbor-offline-installer.tgz
cd harbor

# ویرایش harbor.yml
# تنظیم hostname: 141.11.25.11
# تنظیم port: 5000 یا 80
# تنظیمات proxy در harbor.yml

# نصب Harbor
sudo ./install.sh
```

### 8.3. تنظیمات Registry Mirror در containerd (همه Nodes)

```bash
# روی همه Nodes
# اضافه کردن به /etc/containerd/config.toml
sudo cat >> /etc/containerd/config.toml <<EOF

[plugins."io.containerd.grpc.v1.cri".registry]
  config_path = "/etc/containerd/certs.d"

[plugins."io.containerd.grpc.v1.cri".registry.mirrors]
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."docker.io"]
    endpoint = ["http://141.11.25.11:5000", "https://registry-1.docker.io"]
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."quay.io"]
    endpoint = ["http://141.11.25.11:5000", "https://quay.io"]
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."141.11.25.11:5000"]
    endpoint = ["http://141.11.25.11:5000"]

[plugins."io.containerd.grpc.v1.cri".registry.configs."141.11.25.11:5000".tls]
  insecure_skip_verify = true
EOF

# Restart containerd
sudo systemctl restart containerd
```

### 8.4. اسکریپت برای Pull و Push خودکار Images

```bash
# روی سرور هلند
cat <<'EOF' > /opt/registry/sync-images.sh
#!/bin/bash

# اسکریپت برای sync کردن images از registry های مختلف به registry محلی

REGISTRY="141.11.25.11:5000"
PROXY="http://127.0.0.1:8123"
IMAGE_LIST_FILE="/opt/registry/image-list.txt"

export HTTP_PROXY=$PROXY
export HTTPS_PROXY=$PROXY

if [ ! -f "$IMAGE_LIST_FILE" ]; then
  echo "Creating default image list..."
  cat > $IMAGE_LIST_FILE <<EOL
docker.io/nginx:latest
docker.io/redis:7-alpine
docker.io/postgres:15-alpine
docker.io/mysql:8.0
quay.io/prometheus/prometheus:latest
grafana/grafana:latest
EOL
fi

while IFS= read -r IMAGE; do
  if [ -z "$IMAGE" ] || [[ "$IMAGE" =~ ^# ]]; then
    continue
  fi
  
  echo "Processing: $IMAGE"
  
  # Extract components
  IMAGE_NAME=$(echo $IMAGE | sed 's|.*/||')
  REPO_PATH=$(echo $IMAGE | sed 's|:[^:]*$||' | sed 's|^[^/]*/||')
  
  # Pull
  docker pull $IMAGE || {
    echo "Failed to pull $IMAGE"
    continue
  }
  
  # Tag
  TARGET_IMAGE="${REGISTRY}/${REPO_PATH}"
  docker tag $IMAGE $TARGET_IMAGE
  
  # Push
  docker push $TARGET_IMAGE || {
    echo "Failed to push $TARGET_IMAGE"
    continue
  }
  
  echo "✓ Synced: $IMAGE -> $TARGET_IMAGE"
done < $IMAGE_LIST_FILE

echo "Sync completed!"
EOF

chmod +x /opt/registry/sync-images.sh
```

### 8.5. Cron Job برای Sync منظم

```bash
# روی سرور هلند
# اضافه کردن به crontab
crontab -l > /tmp/crontab.bak
echo "0 2 * * * /opt/registry/sync-images.sh >> /var/log/registry-sync.log 2>&1" >> /tmp/crontab.bak
crontab /tmp/crontab.bak
```

---

## 10. Troubleshooting

### 9.1. مشکل: containerd نمی‌تواند images را pull کند

```bash
# بررسی تنظیمات containerd
sudo containerd config dump | grep -A 20 registry

# بررسی logs
sudo journalctl -u containerd -f

# تست pull دستی
sudo crictl pull 141.11.25.11:5000/calico/cni:v3.26.1
```

### 9.2. مشکل: kubectl نمی‌تواند manifests را دانلود کند

```bash
# بررسی proxy settings
echo $HTTP_PROXY
echo $HTTPS_PROXY

# تست دسترسی
curl --proxy http://141.11.25.11:8123 https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/tigera-operator.yaml

# استفاده از manifests محلی
kubectl create -f /path/to/local/tigera-operator.yaml
```

### 9.3. مشکل: Calico pods در حالت ImagePullBackOff

```bash
# بررسی events
kubectl get events -n calico-system --sort-by='.lastTimestamp'

# بررسی describe pod
kubectl describe pod <pod-name> -n calico-system

# بررسی image pull secrets
kubectl get secrets -n calico-system

# اگر image در registry محلی موجود نیست، دوباره push کنید
# روی سرور هلند
docker push 141.11.25.11:5000/calico/cni:v3.26.1
```

### 9.4. مشکل: دسترسی به Registry از Nodes

```bash
# روی همه Nodes
# تست دسترسی به registry
curl http://141.11.25.11:5000/v2/

# بررسی firewall
sudo firewall-cmd --list-all

# تست pull از registry
sudo crictl pull 141.11.25.11:5000/alpine:latest
```

### 9.5. مشکل: Proxy Connection Timeout

```bash
# روی سرور هلند
# بررسی وضعیت socat
ps aux | grep socat
netstat -tlnp | grep 8123

# Restart socat
pkill socat
nohup socat TCP-LISTEN:8123,fork SOCKS4A:127.0.0.1:$(grep socks /etc/proxychains.conf | head -1 | awk '{print $2}'):$(grep socks /etc/proxychains.conf | head -1 | awk '{print $3}'),socksport=1080 > /tmp/socat.log 2>&1 &

# بررسی logs
tail -f /tmp/socat.log
```

---

## خلاصه مراحل

### روی سرور هلند (141.11.25.11):

1. ✅ تنظیمات Proxy (SOCKS5 و HTTP)
2. ✅ راه‌اندازی Docker Registry
3. ✅ دانلود Calico images و push به registry محلی
4. ✅ دانلود و ویرایش Calico manifests
5. ✅ راه‌اندازی HTTP server برای دسترسی به manifests

### روی Master Node:

1. ✅ تنظیمات Proxy برای containerd
2. ✅ تنظیمات Registry Mirror در containerd
3. ✅ دانلود Calico manifests از سرور هلند
4. ✅ نصب Calico با استفاده از manifests محلی

### روی Worker Nodes:

1. ✅ تنظیمات Proxy برای containerd
2. ✅ تنظیمات Registry Mirror در containerd

---

## نکات مهم

1. **امنیت**: Registry محلی شما insecure است. برای production از TLS استفاده کنید.
2. **Backup**: به طور منظم registry را backup کنید.
3. **Monitoring**: فضای دیسک registry را مانیتور کنید.
4. **Updates**: به طور منظم images را update کنید.

---

<div align="center">

[↑ بازگشت به بالا](#راهنمای-تنظیمات-proxy-و-repository-موقت-برای-kubernetes) | [← بازگشت به صفحه اصلی](Home) | [راهنمای Kubernetes](Kubernetes-Implementation-Guide)

</div>

