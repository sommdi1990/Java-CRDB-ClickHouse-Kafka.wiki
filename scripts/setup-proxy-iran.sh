#!/bin/bash
# اسکریپت تنظیمات Proxy روی سرور ایران (Nodes)
# Usage: ./setup-proxy-iran.sh
# باید روی همه Nodes (Master, Worker, Management) اجرا شود

set -e

NETHERLANDS_IP="141.11.25.11"
SOCKS5_PORT="1080"
HTTP_PROXY_PORT="8123"

echo "=========================================="
echo "تنظیمات Proxy روی سرور ایران"
echo "=========================================="

# بررسی root access
if [ "$EUID" -ne 0 ]; then 
  echo "لطفاً با sudo اجرا کنید"
  exit 1
fi

# 1. نصب proxychains و socat
echo "[1/5] نصب proxychains و socat..."
if command -v apt-get &> /dev/null; then
  sudo apt-get update
  sudo apt-get install -y proxychains4 socat
elif command -v dnf &> /dev/null; then
  sudo dnf install -y proxychains-ng socat
elif command -v yum &> /dev/null; then
  sudo yum install -y proxychains-ng socat
else
  echo "خطا: نمی‌توان proxychains و socat را نصب کرد"
  exit 1
fi
echo "✓ proxychains و socat نصب شدند"

# 2. تنظیمات proxychains
echo "[2/5] تنظیمات proxychains..."
sudo cp /etc/proxychains.conf /etc/proxychains.conf.bak

# اضافه کردن SOCKS5 proxy به proxychains
if ! grep -q "${NETHERLANDS_IP} ${SOCKS5_PORT}" /etc/proxychains.conf; then
  cat <<EOF | sudo tee -a /etc/proxychains.conf
# SOCKS5 Proxy برای دسترسی به اینترنت از طریق سرور هلند
socks5 ${NETHERLANDS_IP} ${SOCKS5_PORT}
EOF
  echo "✓ proxychains تنظیم شد"
else
  echo "✓ proxychains از قبل تنظیم شده است"
fi

# 3. راه‌اندازی socat برای HTTP proxy
echo "[3/5] راه‌اندازی socat..."
# Stop existing socat if running
pkill socat 2>/dev/null || true
sleep 2

# راه‌اندازی socat برای تبدیل SOCKS5 به HTTP
nohup socat TCP-LISTEN:${HTTP_PROXY_PORT},fork SOCKS4A:${NETHERLANDS_IP}:${NETHERLANDS_IP}:${SOCKS5_PORT},socksport=${SOCKS5_PORT} > /tmp/socat.log 2>&1 &

sleep 2

# بررسی وضعیت
if netstat -tlnp 2>/dev/null | grep -q ${HTTP_PROXY_PORT} || ss -tlnp 2>/dev/null | grep -q ${HTTP_PROXY_PORT}; then
  echo "✓ socat راه‌اندازی شد (HTTP proxy روی پورت ${HTTP_PROXY_PORT})"
else
  echo "⚠ هشدار: socat راه‌اندازی نشد. بررسی کنید:"
  echo "  tail -f /tmp/socat.log"
fi

# 4. تنظیمات proxy برای dnf/yum
echo "[4/5] تنظیمات proxy برای dnf/yum..."
if command -v dnf &> /dev/null; then
  sudo mkdir -p /etc/dnf
  cat <<EOF | sudo tee /etc/dnf/proxy.conf
proxy=http://127.0.0.1:${HTTP_PROXY_PORT}
EOF
  echo "✓ dnf proxy تنظیم شد"
elif command -v yum &> /dev/null; then
  sudo mkdir -p /etc/yum.conf.d
  echo "proxy=http://127.0.0.1:${HTTP_PROXY_PORT}" | sudo tee /etc/yum.conf.d/proxy.conf
  echo "✓ yum proxy تنظیم شد"
fi

# 5. تست اتصال
echo "[5/5] تست اتصال..."
if proxychains curl -s -I https://www.google.com > /dev/null 2>&1; then
  echo "✓ اتصال به اینترنت از طریق proxy برقرار است"
else
  echo "⚠ هشدار: اتصال به اینترنت برقرار نیست"
  echo "لطفاً بررسی کنید:"
  echo "  - SOCKS5 proxy روی سرور هلند فعال است"
  echo "  - Firewall اجازه اتصال به ${NETHERLANDS_IP}:${SOCKS5_PORT} را می‌دهد"
fi

echo ""
echo "=========================================="
echo "تنظیمات کامل شد!"
echo "=========================================="
echo ""
echo "استفاده:"
echo "  proxychains <command>  # برای دستورات که نیاز به اینترنت دارند"
echo "  curl --proxy http://127.0.0.1:${HTTP_PROXY_PORT} <url>  # برای HTTP proxy"
echo ""
echo "برای بررسی وضعیت socat:"
echo "  tail -f /tmp/socat.log"
echo "  netstat -tlnp | grep ${HTTP_PROXY_PORT}"
echo ""

