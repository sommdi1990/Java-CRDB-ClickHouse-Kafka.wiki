#!/bin/bash
# اسکریپت تنظیمات Proxy و Registry Mirror برای containerd
# Usage: ./setup-containerd-proxy.sh

set -e

REGISTRY_IP="127.0.0.1"  # localhost از طریق SSH tunnel
REGISTRY_PORT="5000"

echo "=========================================="
echo "تنظیمات Proxy و Registry برای containerd"
echo "=========================================="

# بررسی root access
if [ "$EUID" -ne 0 ]; then 
  echo "لطفاً با sudo اجرا کنید"
  exit 1
fi

# بررسی SSH tunnel
echo "[0/4] بررسی SSH tunnel..."
if ! curl -s http://127.0.0.1:${REGISTRY_PORT}/v2/ > /dev/null 2>&1; then
  echo "⚠ هشدار: SSH tunnel به Registry برقرار نیست"
  echo "لطفاً ابتدا SSH tunnel را راه‌اندازی کنید:"
  echo "  ./setup-ssh-tunnel.sh"
  echo ""
  read -p "آیا می‌خواهید ادامه دهید؟ (y/n) " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
  fi
else
  echo "✓ SSH tunnel برقرار است"
fi

# 1. تنظیمات containerd config.toml
echo "[1/4] تنظیمات containerd config.toml..."

# Backup config موجود
if [ -f /etc/containerd/config.toml ]; then
  cp /etc/containerd/config.toml /etc/containerd/config.toml.bak.$(date +%Y%m%d_%H%M%S)
  echo "✓ Backup از config.toml گرفته شد"
else
  containerd config default | tee /etc/containerd/config.toml
  echo "✓ config.toml پیش‌فرض ایجاد شد"
fi

# اضافه کردن registry mirror
if ! grep -q "\[plugins.\"io.containerd.grpc.v1.cri\".registry.mirrors.\"${REGISTRY_IP}:${REGISTRY_PORT}\"\]" /etc/containerd/config.toml; then
  # پیدا کردن محل مناسب برای اضافه کردن
  if grep -q "\[plugins.\"io.containerd.grpc.v1.cri\".registry.mirrors\]" /etc/containerd/config.toml; then
    # اضافه کردن بعد از [mirrors]
    sed -i "/\[plugins.\"io.containerd.grpc.v1.cri\".registry.mirrors\]/a\  [plugins.\"io.containerd.grpc.v1.cri\".registry.mirrors.\"${REGISTRY_IP}:${REGISTRY_PORT}\"]\n    endpoint = [\"http://${REGISTRY_IP}:${REGISTRY_PORT}\"]" /etc/containerd/config.toml
  else
    # اضافه کردن بخش جدید
    cat <<EOF >> /etc/containerd/config.toml

[plugins."io.containerd.grpc.v1.cri".registry.mirrors]
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."${REGISTRY_IP}:${REGISTRY_PORT}"]
    endpoint = ["http://${REGISTRY_IP}:${REGISTRY_PORT}"]
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."docker.io"]
    endpoint = ["http://${REGISTRY_IP}:${REGISTRY_PORT}", "https://registry-1.docker.io"]
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."quay.io"]
    endpoint = ["http://${REGISTRY_IP}:${REGISTRY_PORT}", "https://quay.io"]
EOF
  fi
  echo "✓ Registry mirrors اضافه شد"
else
  echo "✓ Registry mirrors از قبل موجود است"
fi

# اضافه کردن insecure registry config
if ! grep -q "\[plugins.\"io.containerd.grpc.v1.cri\".registry.configs.\"${REGISTRY_IP}:${REGISTRY_PORT}\"\]" /etc/containerd/config.toml; then
  if grep -q "\[plugins.\"io.containerd.grpc.v1.cri\".registry.configs\]" /etc/containerd/config.toml; then
    sed -i "/\[plugins.\"io.containerd.grpc.v1.cri\".registry.configs\]/a\  [plugins.\"io.containerd.grpc.v1.cri\".registry.configs.\"${REGISTRY_IP}:${REGISTRY_PORT}\".tls]\n    insecure_skip_verify = true" /etc/containerd/config.toml
  else
    cat <<EOF >> /etc/containerd/config.toml

[plugins."io.containerd.grpc.v1.cri".registry.configs]
  [plugins."io.containerd.grpc.v1.cri".registry.configs."${REGISTRY_IP}:${REGISTRY_PORT}".tls]
    insecure_skip_verify = true
EOF
  fi
  echo "✓ Insecure registry config اضافه شد"
else
  echo "✓ Insecure registry config از قبل موجود است"
fi

# 2. Restart containerd
echo "[2/4] Restart containerd..."
systemctl restart containerd
sleep 3
systemctl status containerd --no-pager | head -5
echo "✓ containerd restart شد"

# 3. تست pull image
echo "[3/4] تست pull image از registry محلی..."
crictl pull ${REGISTRY_IP}:${REGISTRY_PORT}/alpine:latest && echo "✓ تست pull موفق بود" || echo "⚠ تست pull ناموفق (ممکن است image موجود نباشد)"

# 4. بررسی تنظیمات
echo "[4/4] بررسی تنظیمات..."
containerd config dump | grep -A 10 registry || echo "⚠ تنظیمات registry یافت نشد"

echo ""
echo "=========================================="
echo "تنظیمات کامل شد!"
echo "=========================================="
echo "Registry: http://${REGISTRY_IP}:${REGISTRY_PORT} (از طریق SSH tunnel)"
echo ""
echo "⚠ مهم: Registry از طریق SSH tunnel در دسترس است"
echo "مطمئن شوید که SSH tunnel فعال است:"
echo "  sudo systemctl status registry-tunnel.service"
echo ""

