# اسکریپت‌های راه‌اندازی Proxy و Registry

این دایرکتوری شامل اسکریپت‌های مورد نیاز برای راه‌اندازی Proxy و Registry محلی برای Kubernetes است.

## فهرست اسکریپت‌ها

### 1. `setup-proxy-iran.sh` ⭐ جدید

**مکان اجرا:** همه Nodes (سرور ایران)  
**توضیحات:** تنظیمات کامل Proxy روی سرور ایران

**کارهایی که انجام می‌دهد:**

- نصب proxychains و socat
- تنظیمات proxychains برای اتصال به سرور هلند
- راه‌اندازی socat برای تبدیل SOCKS5 به HTTP
- تنظیمات proxy برای dnf/yum
- تست اتصال

**استفاده:**

```bash
chmod +x setup-proxy-iran.sh
sudo ./setup-proxy-iran.sh
```

---

### 2. `setup-ssh-tunnel.sh` ⭐ جدید

**مکان اجرا:** همه Nodes (Master و Worker)  
**توضیحات:** راه‌اندازی SSH Tunnel برای دسترسی به Registry از طریق SSH

**کارهایی که انجام می‌دهد:**

- نصب autossh
- ایجاد SSH key (در صورت نیاز)
- کپی SSH key به سرور هلند
- ایجاد systemd service برای SSH tunnel دائمی
- راه‌اندازی و فعال‌سازی tunnel

**استفاده:**

```bash
chmod +x setup-ssh-tunnel.sh
./setup-ssh-tunnel.sh
```

---

### 3. `setup-proxy-netherlands.sh`

**مکان اجرا:** سرور هلند (141.11.25.11)  
**توضیحات:** تنظیمات کامل Proxy و Docker Registry روی سرور هلند

**کارهایی که انجام می‌دهد:**

- تنظیم Environment Variables برای Proxy
- تنظیمات Docker Proxy
- راه‌اندازی Docker Registry
- تنظیمات Firewall
- دانلود Calico Images
- دانلود و ویرایش Calico Manifests

**استفاده:**

```bash
chmod +x setup-proxy-netherlands.sh
./setup-proxy-netherlands.sh
```

---

### 4. `download-calico-images.sh`

**مکان اجرا:** سرور هلند (141.11.25.11)  
**توضیحات:** دانلود و Push کردن Calico Images به Registry محلی

**کارهایی که انجام می‌دهد:**

- دانلود تمام Calico Images مورد نیاز
- Tag کردن Images برای Registry محلی
- Push کردن Images به Registry

**استفاده:**

```bash
chmod +x download-calico-images.sh
./download-calico-images.sh
```

---

### 5. `start-manifests-server.sh`

**مکان اجرا:** سرور هلند (141.11.25.11)  
**توضیحات:** راه‌اندازی HTTP Server برای دسترسی به Calico Manifests

**کارهایی که انجام می‌دهد:**

- راه‌اندازی Python HTTP Server روی پورت 8080
- دسترسی به Manifests از طریق HTTP

**استفاده:**

```bash
chmod +x start-manifests-server.sh
./start-manifests-server.sh
```

---

### 6. `setup-containerd-proxy.sh`

**مکان اجرا:** همه Nodes (Master و Worker)  
**توضیحات:** تنظیمات Proxy و Registry Mirror برای containerd

**کارهایی که انجام می‌دهد:**

- تنظیمات Proxy برای containerd service
- اضافه کردن Registry Mirror به containerd config
- تنظیمات Insecure Registry
- Restart containerd

**استفاده:**

```bash
chmod +x setup-containerd-proxy.sh
sudo ./setup-containerd-proxy.sh
```

---

### 7. `install-calico-offline.sh`

**مکان اجرا:** Master Node  
**توضیحات:** نصب Calico با استفاده از Registry و Manifests محلی

**کارهایی که انجام می‌دهد:**

- دانلود Calico Manifests از سرور هلند
- بررسی وجود Images در Registry
- نصب Tigera Operator
- نصب Calico Custom Resources

**استفاده:**

```bash
chmod +x install-calico-offline.sh
./install-calico-offline.sh
```

---

## ترتیب اجرا

### مرحله 1: روی سرور هلند

```bash
# 1. تنظیمات اولیه
./setup-proxy-netherlands.sh

# 2. دانلود Calico Images (اگر در مرحله 1 انجام نشد)
./download-calico-images.sh

# 3. راه‌اندازی HTTP Server
./start-manifests-server.sh
```

### مرحله 2: روی Master Node

```bash
# 1. تنظیمات containerd
sudo ./setup-containerd-proxy.sh

# 2. نصب Calico
./install-calico-offline.sh
```

### مرحله 3: روی Worker Nodes

```bash
# تنظیمات containerd
sudo ./setup-containerd-proxy.sh
```

---

## تنظیمات قابل تغییر

در ابتدای هر اسکریپت می‌توانید تنظیمات زیر را تغییر دهید:

```bash
REGISTRY_IP="141.11.25.11"      # IP سرور هلند
REGISTRY_PORT="5000"            # پورت Registry
PROXY_HTTP="127.0.0.1:8123"    # HTTP Proxy
PROXY_SOCKS="127.0.0.1:1080"   # SOCKS5 Proxy
```

---

## Troubleshooting

### مشکل: اسکریپت با خطای Permission Denied مواجه می‌شود

```bash
chmod +x script-name.sh
```

### مشکل: containerd restart نمی‌شود

```bash
sudo systemctl status containerd
sudo journalctl -u containerd -f
```

### مشکل: Images در Registry موجود نیستند

```bash
# روی سرور هلند
./download-calico-images.sh
```

---

## نکات مهم

1. ✅ همه اسکریپت‌ها باید executable باشند (`chmod +x`)
2. ✅ اسکریپت‌های containerd نیاز به sudo دارند
3. ✅ قبل از اجرا، تنظیمات IP و Port را بررسی کنید
4. ✅ Firewall باید پورت‌های 5000 و 8080 را باز کند

---

## پشتیبانی

برای اطلاعات بیشتر به [راهنمای کامل Proxy](Kubernetes-Proxy-Setup) مراجعه کنید.

