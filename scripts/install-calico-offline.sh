#!/bin/bash
# اسکریپت نصب Calico با استفاده از Registry محلی
# Usage: ./install-calico-offline.sh

set -e

REGISTRY_IP="127.0.0.1"  # localhost از طریق SSH tunnel
REGISTRY_PORT="5000"
NETHERLANDS_IP="141.11.25.11"
SSH_PORT="111"

echo "=========================================="
echo "نصب Calico با استفاده از Registry محلی"
echo "=========================================="

# بررسی kubectl
if ! command -v kubectl &> /dev/null; then
  echo "خطا: kubectl نصب نیست"
  exit 1
fi

# بررسی اتصال به cluster
if ! kubectl cluster-info &> /dev/null; then
  echo "خطا: اتصال به Kubernetes cluster برقرار نیست"
  exit 1
fi

echo "✓ اتصال به cluster برقرار است"

# بررسی SSH tunnel
if ! curl -s http://127.0.0.1:${REGISTRY_PORT}/v2/ > /dev/null 2>&1; then
  echo "⚠ هشدار: SSH tunnel به Registry برقرار نیست"
  echo "لطفاً ابتدا SSH tunnel را راه‌اندازی کنید:"
  echo "  ./setup-ssh-tunnel.sh"
  exit 1
fi

# 1. دانلود Manifests
echo "[1/3] دانلود Calico Manifests..."
mkdir -p ~/calico-setup
cd ~/calico-setup

# کپی از سرور هلند با استفاده از SCP
echo "کپی کردن manifests از سرور هلند..."
scp -P ${SSH_PORT} user@${NETHERLANDS_IP}:/opt/registry/manifests/calico/*.yaml . 2>/dev/null || {
  echo "⚠ نتوانست از SCP استفاده کند. تلاش برای دانلود مستقیم..."
  
  # استفاده از proxychains برای دانلود مستقیم
  if command -v proxychains &> /dev/null; then
    proxychains curl -o tigera-operator.yaml \
      https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/tigera-operator.yaml
    
    proxychains curl -o custom-resources.yaml \
      https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/custom-resources.yaml
    
    # ویرایش manifests برای استفاده از registry محلی
    echo "ویرایش manifests برای استفاده از registry محلی..."
    sed -i "s|docker.io/calico/|${REGISTRY_IP}:${REGISTRY_PORT}/calico/|g" tigera-operator.yaml
    sed -i "s|quay.io/tigera/|${REGISTRY_IP}:${REGISTRY_PORT}/tigera/|g" tigera-operator.yaml
    sed -i "s|docker.io/calico/|${REGISTRY_IP}:${REGISTRY_PORT}/calico/|g" custom-resources.yaml
  else
    echo "خطا: نمی‌توان manifests را دانلود کرد"
    echo "لطفاً دستی از سرور هلند کپی کنید:"
    echo "  scp -P ${SSH_PORT} user@${NETHERLANDS_IP}:/opt/registry/manifests/calico/*.yaml ~/calico-setup/"
    exit 1
  fi
}

# بررسی وجود manifests
if [ ! -f tigera-operator.yaml ] || [ ! -f custom-resources.yaml ]; then
  echo "خطا: manifests یافت نشد"
  exit 1
fi

echo "✓ Manifests آماده است"

# 2. بررسی Images در Registry
echo "[2/3] بررسی Images در Registry..."
REQUIRED_IMAGES=(
  "127.0.0.1:${REGISTRY_PORT}/calico/cni:v3.26.1"
  "127.0.0.1:${REGISTRY_PORT}/calico/node:v3.26.1"
  "127.0.0.1:${REGISTRY_PORT}/calico/kube-controllers:v3.26.1"
  "127.0.0.1:${REGISTRY_PORT}/calico/pod2daemon-flexvol:v3.26.1"
  "127.0.0.1:${REGISTRY_PORT}/tigera/operator:v1.32.0"
)

MISSING_IMAGES=0
for IMAGE in "${REQUIRED_IMAGES[@]}"; do
  IMAGE_PATH=$(echo $IMAGE | sed 's|127.0.0.1:5000/||')
  if curl -s -f "http://127.0.0.1:${REGISTRY_PORT}/v2/${IMAGE_PATH}/manifests/latest" > /dev/null 2>&1 || \
     curl -s -f "http://127.0.0.1:${REGISTRY_PORT}/v2/${IMAGE_PATH%:*}/manifests/${IMAGE_PATH#*:}" > /dev/null 2>&1; then
    echo "  ✓ $IMAGE"
  else
    echo "  ✗ $IMAGE (موجود نیست)"
    MISSING_IMAGES=1
  fi
done

if [ $MISSING_IMAGES -eq 1 ]; then
  echo ""
  echo "⚠ هشدار: برخی images در registry موجود نیستند"
  echo "لطفاً روی سرور هلند اسکریپت download-calico-images.sh را اجرا کنید"
  read -p "آیا می‌خواهید ادامه دهید؟ (y/n) " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
  fi
fi

# 3. نصب Calico
echo "[3/3] نصب Calico..."

# نصب Operator
echo "نصب Tigera Operator..."
kubectl create -f tigera-operator.yaml

# صبر برای آماده شدن operator
echo "صبر برای آماده شدن Operator..."
sleep 10
kubectl wait --for=condition=available --timeout=300s deployment/tigera-operator -n tigera-operator-system || true

# نصب Custom Resources
echo "نصب Calico Custom Resources..."
kubectl create -f custom-resources.yaml

# بررسی وضعیت
echo ""
echo "بررسی وضعیت Calico..."
sleep 5
kubectl get pods -n tigera-operator-system
kubectl get pods -n calico-system 2>/dev/null || echo "Calico system namespace در حال ایجاد..."

echo ""
echo "=========================================="
echo "نصب Calico شروع شد!"
echo "=========================================="
echo ""
echo "برای بررسی وضعیت:"
echo "  kubectl get pods -n calico-system"
echo "  kubectl get pods -n tigera-operator-system"
echo "  kubectl get nodes"
echo ""
echo "برای بررسی logs:"
echo "  kubectl logs -n calico-system -l k8s-app=calico-node"
echo ""

