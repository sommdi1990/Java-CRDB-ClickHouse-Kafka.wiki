#!/bin/bash
# اسکریپت دانلود و Push کردن Calico Images به Registry محلی
# Usage: ./download-calico-images.sh
# باید روی سرور هلند اجرا شود

set -e

REGISTRY_IP="127.0.0.1"  # localhost
REGISTRY_PORT="5000"
REGISTRY="${REGISTRY_IP}:${REGISTRY_PORT}"
# نکته: این اسکریپت روی سرور هلند اجرا می‌شود که اینترنت آزاد دارد

echo "=========================================="
echo "دانلود و Push Calico Images"
echo "=========================================="

# بررسی Docker
if ! command -v docker &> /dev/null; then
  echo "خطا: Docker نصب نیست"
  exit 1
fi

# سرور هلند اینترنت آزاد دارد، نیازی به proxychains نیست

# لیست Calico Images (نسخه 3.26.1)
declare -A CALICO_IMAGES=(
  ["docker.io/calico/cni:v3.26.1"]="calico/cni:v3.26.1"
  ["docker.io/calico/node:v3.26.1"]="calico/node:v3.26.1"
  ["docker.io/calico/kube-controllers:v3.26.1"]="calico/kube-controllers:v3.26.1"
  ["docker.io/calico/pod2daemon-flexvol:v3.26.1"]="calico/pod2daemon-flexvol:v3.26.1"
  ["quay.io/tigera/operator:v1.32.0"]="tigera/operator:v1.32.0"
  ["docker.io/calico/typha:v3.26.1"]="calico/typha:v3.26.1"
)

TOTAL=${#CALICO_IMAGES[@]}
CURRENT=0
FAILED=0

for SOURCE_IMAGE in "${!CALICO_IMAGES[@]}"; do
  CURRENT=$((CURRENT + 1))
  TARGET_PATH="${CALICO_IMAGES[$SOURCE_IMAGE]}"
  TARGET_IMAGE="${REGISTRY}/${TARGET_PATH}"
  
  echo ""
  echo "[${CURRENT}/${TOTAL}] Processing: $SOURCE_IMAGE"
  echo "  Target: $TARGET_IMAGE"
  
  # Pull image مستقیماً (اینترنت آزاد)
  echo "  → Pulling..."
  if docker pull "$SOURCE_IMAGE"; then
    echo "    ✓ Pulled successfully"
  else
    echo "    ✗ Failed to pull"
    FAILED=$((FAILED + 1))
    continue
  fi
  
  # Tag image
  echo "  → Tagging..."
  docker tag "$SOURCE_IMAGE" "$TARGET_IMAGE"
  echo "    ✓ Tagged"
  
  # Push image
  echo "  → Pushing to registry..."
  if docker push "$TARGET_IMAGE"; then
    echo "    ✓ Pushed successfully"
  else
    echo "    ✗ Failed to push"
    FAILED=$((FAILED + 1))
    continue
  fi
  
  # Cleanup (حذف image اصلی برای صرفه‌جویی در فضا)
  echo "  → Cleaning up..."
  docker rmi "$SOURCE_IMAGE" 2>/dev/null || true
  echo "    ✓ Cleaned up"
done

echo ""
echo "=========================================="
if [ $FAILED -eq 0 ]; then
  echo "✓ همه Images با موفقیت دانلود و Push شدند!"
else
  echo "⚠ $FAILED image ناموفق بود"
fi
echo "=========================================="
echo ""
echo "Images در دسترس در:"
for TARGET_PATH in "${CALICO_IMAGES[@]}"; do
  echo "  ${REGISTRY}/${TARGET_PATH}"
done
echo ""

