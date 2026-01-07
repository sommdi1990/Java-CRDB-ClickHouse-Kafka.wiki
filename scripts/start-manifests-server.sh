#!/bin/bash
# اسکریپت راه‌اندازی HTTP Server برای دسترسی به Manifests
# Usage: ./start-manifests-server.sh
# باید روی سرور هلند اجرا شود

set -e

MANIFESTS_DIR="/opt/registry/manifests/calico"
PORT="8080"
# فقط روی localhost اجرا می‌شود (از طریق SSH tunnel در دسترس است)

echo "=========================================="
echo "راه‌اندازی HTTP Server برای Manifests"
echo "=========================================="

# بررسی وجود manifests
if [ ! -d "$MANIFESTS_DIR" ]; then
  echo "خطا: دایرکتوری manifests یافت نشد: $MANIFESTS_DIR"
  exit 1
fi

# بررسی وجود Python
if command -v python3 &> /dev/null; then
  PYTHON_CMD="python3"
elif command -v python &> /dev/null; then
  PYTHON_CMD="python"
else
  echo "خطا: Python نصب نیست"
  exit 1
fi

# Stop existing server if running
if lsof -Pi :${PORT} -sTCP:LISTEN -t >/dev/null ; then
  echo "متوقف کردن سرور موجود..."
  kill $(lsof -t -i:${PORT}) 2>/dev/null || true
  sleep 2
fi

# Start HTTP server (فقط روی localhost)
echo "راه‌اندازی HTTP Server روی پورت $PORT (localhost)..."
cd "$MANIFESTS_DIR"

# استفاده از nohup برای اجرای background (فقط localhost)
nohup $PYTHON_CMD -m http.server ${PORT} --bind 127.0.0.1 > /tmp/manifests-server.log 2>&1 &

sleep 2

# بررسی وضعیت
if lsof -Pi :${PORT} -sTCP:LISTEN -t >/dev/null ; then
  echo "✓ HTTP Server راه‌اندازی شد (فقط روی localhost)"
  echo ""
  echo "⚠ مهم: Server فقط روی localhost در دسترس است"
  echo "برای دسترسی از Nodes، از SSH tunnel استفاده کنید:"
  echo "  ssh -f -N -L 8080:127.0.0.1:8080 -p 111 user@141.11.25.11"
  echo ""
  echo "یا از SCP استفاده کنید:"
  echo "  scp -P 111 user@141.11.25.11:/opt/registry/manifests/calico/*.yaml ~/calico-setup/"
  echo ""
  echo "برای مشاهده logs:"
  echo "  tail -f /tmp/manifests-server.log"
  echo ""
  echo "برای متوقف کردن:"
  echo "  kill \$(lsof -t -i:${PORT})"
else
  echo "✗ خطا در راه‌اندازی HTTP Server"
  echo "Logs:"
  cat /tmp/manifests-server.log
  exit 1
fi

