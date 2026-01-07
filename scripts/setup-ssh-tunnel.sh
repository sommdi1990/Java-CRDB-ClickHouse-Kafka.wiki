#!/bin/bash
# اسکریپت راه‌اندازی SSH Tunnel برای دسترسی به Registry
# Usage: ./setup-ssh-tunnel.sh
# باید روی سرور ایران (Nodes) اجرا شود

set -e

NETHERLANDS_IP="141.11.25.11"
SSH_PORT="111"
REGISTRY_PORT="5000"
MANIFESTS_PORT="8080"
SSH_USER="${SSH_USER:-$(whoami)}"

echo "=========================================="
echo "راه‌اندازی SSH Tunnel برای Registry"
echo "=========================================="

# بررسی autossh
if ! command -v autossh &> /dev/null; then
  echo "[1/4] نصب autossh..."
  if command -v apt-get &> /dev/null; then
    sudo apt-get update
    sudo apt-get install -y autossh
  elif command -v dnf &> /dev/null; then
    sudo dnf install -y autossh
  elif command -v yum &> /dev/null; then
    sudo yum install -y autossh
  else
    echo "خطا: نمی‌توان autossh را نصب کرد"
    exit 1
  fi
else
  echo "[1/4] autossh نصب است"
fi

# بررسی SSH key
echo "[2/4] بررسی SSH key..."
if [ ! -f ~/.ssh/id_rsa ] && [ ! -f ~/.ssh/id_ed25519 ]; then
  echo "ایجاد SSH key..."
  ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N "" -q
fi

# کپی کردن public key به سرور هلند
echo "[3/4] کپی کردن SSH key به سرور هلند..."
echo "لطفاً password سرور هلند را وارد کنید:"
ssh-copy-id -i ~/.ssh/id_rsa.pub -p ${SSH_PORT} ${SSH_USER}@${NETHERLANDS_IP} || {
  echo "⚠ هشدار: نتوانست SSH key را کپی کرد. ممکن است از قبل کپی شده باشد."
}

# ایجاد systemd service برای SSH tunnel
echo "[4/4] ایجاد systemd service..."
sudo mkdir -p /etc/systemd/system

cat <<EOF | sudo tee /etc/systemd/system/registry-tunnel.service
[Unit]
Description=SSH Tunnel to Netherlands Registry
After=network.target

[Service]
Type=simple
User=$(whoami)
ExecStart=/usr/bin/autossh -M 0 -f -N -o "ServerAliveInterval 60" -o "ServerAliveCountMax 3" -o "StrictHostKeyChecking=no" -L ${REGISTRY_PORT}:127.0.0.1:${REGISTRY_PORT} -p ${SSH_PORT} ${SSH_USER}@${NETHERLANDS_IP}
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# فعال‌سازی و راه‌اندازی
sudo systemctl daemon-reload
sudo systemctl enable registry-tunnel.service
sudo systemctl start registry-tunnel.service

sleep 3

# بررسی وضعیت
if sudo systemctl is-active --quiet registry-tunnel.service; then
  echo "✓ SSH Tunnel راه‌اندازی شد"
  echo ""
  echo "بررسی اتصال..."
  sleep 2
  if curl -s http://127.0.0.1:${REGISTRY_PORT}/v2/ > /dev/null 2>&1; then
    echo "✓ اتصال به Registry برقرار است"
  else
    echo "⚠ هشدار: اتصال به Registry برقرار نیست. لطفاً بررسی کنید:"
    echo "  sudo systemctl status registry-tunnel.service"
    echo "  sudo journalctl -u registry-tunnel.service -f"
  fi
else
  echo "✗ خطا در راه‌اندازی SSH Tunnel"
  sudo systemctl status registry-tunnel.service
  exit 1
fi

echo ""
echo "=========================================="
echo "تنظیمات کامل شد!"
echo "=========================================="
echo "Registry در دسترس است در: http://127.0.0.1:${REGISTRY_PORT}"
echo ""
echo "دستورات مفید:"
echo "  sudo systemctl status registry-tunnel.service"
echo "  sudo systemctl restart registry-tunnel.service"
echo "  sudo journalctl -u registry-tunnel.service -f"
echo ""

