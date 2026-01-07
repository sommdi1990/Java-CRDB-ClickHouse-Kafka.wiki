#!/bin/bash
# اسکریپت بررسی وضعیت Proxy و Registry
# Usage: ./check-status.sh [netherlands|master|worker]

set -e

REGISTRY_IP="141.11.25.11"
REGISTRY_PORT="5000"
PROXY_HTTP="127.0.0.1:8123"
PROXY_SOCKS="127.0.0.1:1080"

NODE_TYPE=${1:-"all"}

echo "=========================================="
echo "بررسی وضعیت Proxy و Registry"
echo "=========================================="

check_netherlands() {
  echo ""
  echo "[بررسی سرور هلند]"
  
  # بررسی SOCKS5 Proxy
  echo -n "SOCKS5 Proxy (${PROXY_SOCKS}): "
  if curl --socks5 ${PROXY_SOCKS} -s -o /dev/null -w "%{http_code}" https://www.google.com --max-time 5 | grep -q "200\|301\|302"; then
    echo "✓ فعال"
  else
    echo "✗ غیرفعال"
  fi
  
  # بررسی HTTP Proxy
  echo -n "HTTP Proxy (${PROXY_HTTP}): "
  if curl --proxy http://${PROXY_HTTP} -s -o /dev/null -w "%{http_code}" https://www.google.com --max-time 5 | grep -q "200\|301\|302"; then
    echo "✓ فعال"
  else
    echo "✗ غیرفعال"
  fi
  
  # بررسی Docker Registry
  echo -n "Docker Registry (${REGISTRY_IP}:${REGISTRY_PORT}): "
  if curl -s -o /dev/null -w "%{http_code}" http://${REGISTRY_IP}:${REGISTRY_PORT}/v2/ --max-time 5 | grep -q "200\|401"; then
    echo "✓ فعال"
  else
    echo "✗ غیرفعال"
  fi
  
  # بررسی Docker Container
  echo -n "Docker Registry Container: "
  if docker ps | grep -q registry; then
    echo "✓ در حال اجرا"
    docker ps | grep registry
  else
    echo "✗ متوقف"
  fi
  
  # بررسی HTTP Server برای Manifests
  echo -n "Manifests HTTP Server (پورت 8080): "
  if lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
    echo "✓ فعال"
  else
    echo "✗ غیرفعال"
  fi
  
  # بررسی Environment Variables
  echo -n "Environment Variables (Proxy): "
  if [ -n "$HTTP_PROXY" ] || [ -n "$http_proxy" ]; then
    echo "✓ تنظیم شده"
    echo "  HTTP_PROXY=$HTTP_PROXY"
    echo "  HTTPS_PROXY=$HTTPS_PROXY"
  else
    echo "✗ تنظیم نشده"
  fi
  
  # بررسی Images در Registry
  echo ""
  echo "Images موجود در Registry:"
  curl -s http://${REGISTRY_IP}:${REGISTRY_PORT}/v2/_catalog 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "  (خطا در دریافت لیست)"
}

check_master() {
  echo ""
  echo "[بررسی Master Node]"
  
  # بررسی kubectl
  echo -n "kubectl: "
  if command -v kubectl &> /dev/null; then
    echo "✓ نصب شده"
    kubectl version --client --short 2>/dev/null || echo "  (خطا در اتصال به cluster)"
  else
    echo "✗ نصب نشده"
  fi
  
  # بررسی اتصال به Cluster
  echo -n "اتصال به Cluster: "
  if kubectl cluster-info &> /dev/null; then
    echo "✓ برقرار"
    kubectl get nodes 2>/dev/null || echo "  (خطا در دریافت nodes)"
  else
    echo "✗ برقرار نیست"
  fi
  
  # بررسی Calico
  echo -n "Calico Operator: "
  if kubectl get deployment tigera-operator -n tigera-operator-system &> /dev/null; then
    echo "✓ نصب شده"
    kubectl get pods -n tigera-operator-system 2>/dev/null || true
  else
    echo "✗ نصب نشده"
  fi
  
  echo -n "Calico System: "
  if kubectl get namespace calico-system &> /dev/null; then
    echo "✓ نصب شده"
    kubectl get pods -n calico-system 2>/dev/null || true
  else
    echo "✗ نصب نشده"
  fi
  
  # بررسی containerd
  check_containerd
}

check_worker() {
  echo ""
  echo "[بررسی Worker Node]"
  check_containerd
}

check_containerd() {
  echo ""
  echo "[بررسی containerd]"
  
  # بررسی سرویس containerd
  echo -n "containerd Service: "
  if systemctl is-active --quiet containerd; then
    echo "✓ فعال"
  else
    echo "✗ غیرفعال"
  fi
  
  # بررسی تنظیمات Proxy
  echo -n "Proxy در containerd service: "
  if [ -f /etc/systemd/system/containerd.service.d/http-proxy.conf ]; then
    echo "✓ تنظیم شده"
    cat /etc/systemd/system/containerd.service.d/http-proxy.conf | grep -E "HTTP_PROXY|HTTPS_PROXY" || true
  else
    echo "✗ تنظیم نشده"
  fi
  
  # بررسی Registry Mirror
  echo -n "Registry Mirror در config.toml: "
  if grep -q "${REGISTRY_IP}:${REGISTRY_PORT}" /etc/containerd/config.toml 2>/dev/null; then
    echo "✓ تنظیم شده"
  else
    echo "✗ تنظیم نشده"
  fi
  
  # تست Pull از Registry
  echo -n "تست Pull از Registry: "
  if sudo crictl pull ${REGISTRY_IP}:${REGISTRY_PORT}/alpine:latest &> /dev/null; then
    echo "✓ موفق"
    sudo crictl rmi ${REGISTRY_IP}:${REGISTRY_PORT}/alpine:latest &> /dev/null || true
  else
    echo "✗ ناموفق"
  fi
  
  # بررسی دسترسی به Registry
  echo -n "دسترسی به Registry (HTTP): "
  if curl -s -o /dev/null -w "%{http_code}" http://${REGISTRY_IP}:${REGISTRY_PORT}/v2/ --max-time 5 | grep -q "200\|401"; then
    echo "✓ برقرار"
  else
    echo "✗ برقرار نیست"
  fi
}

# تشخیص نوع Node
if [ "$NODE_TYPE" = "netherlands" ] || [ "$NODE_TYPE" = "all" ]; then
  check_netherlands
fi

if [ "$NODE_TYPE" = "master" ] || [ "$NODE_TYPE" = "all" ]; then
  if kubectl cluster-info &> /dev/null; then
    check_master
  else
    echo ""
    echo "[بررسی Master Node]"
    echo "✗ اتصال به cluster برقرار نیست"
  fi
fi

if [ "$NODE_TYPE" = "worker" ] || [ "$NODE_TYPE" = "all" ]; then
  check_worker
fi

echo ""
echo "=========================================="
echo "بررسی کامل شد"
echo "=========================================="

