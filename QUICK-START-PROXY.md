# راهنمای سریع: تنظیمات Proxy و نصب Calico

<div align="right">

[← بازگشت به صفحه اصلی](Home) | [راهنمای کامل Proxy](Kubernetes-Proxy-Setup)

</div>

---

## خلاصه مراحل

### مرحله 1: روی سرور هلند (141.11.25.11:111)

```bash
# 1. کپی کردن اسکریپت‌ها
scp -P 111 scripts/setup-proxy-netherlands.sh user@141.11.25.11:~/
scp -P 111 scripts/download-calico-images.sh user@141.11.25.11:~/
scp -P 111 scripts/start-manifests-server.sh user@141.11.25.11:~/

# 2. SSH به سرور هلند
ssh -p 111 user@141.11.25.11

# 3. اجرای تنظیمات
chmod +x setup-proxy-netherlands.sh
./setup-proxy-netherlands.sh

# 4. دانلود Calico images
chmod +x download-calico-images.sh
./download-calico-images.sh

# 5. راه‌اندازی HTTP server برای manifests
chmod +x start-manifests-server.sh
./start-manifests-server.sh
```

### مرحله 2: روی Master Node

```bash
# 1. کپی کردن اسکریپت‌ها
scp scripts/setup-ssh-tunnel.sh user@k8s-master:~/
scp scripts/setup-containerd-proxy.sh user@k8s-master:~/
scp scripts/install-calico-offline.sh user@k8s-master:~/

# 2. SSH به Master Node
ssh user@k8s-master

# 3. راه‌اندازی SSH Tunnel (مهم!)
chmod +x setup-ssh-tunnel.sh
./setup-ssh-tunnel.sh

# 4. تنظیمات containerd
chmod +x setup-containerd-proxy.sh
sudo ./setup-containerd-proxy.sh

# 5. نصب Calico
chmod +x install-calico-offline.sh
./install-calico-offline.sh
```

### مرحله 3: روی Worker Nodes

```bash
# روی هر Worker Node (k8s-worker1, k8s-worker2)
# 1. کپی کردن اسکریپت SSH tunnel
scp scripts/setup-ssh-tunnel.sh user@k8s-worker1:~/
scp scripts/setup-containerd-proxy.sh user@k8s-worker1:~/

# 2. SSH به Worker Node
ssh user@k8s-worker1

# 3. راه‌اندازی SSH Tunnel
chmod +x setup-ssh-tunnel.sh
./setup-ssh-tunnel.sh

# 4. تنظیمات containerd
chmod +x setup-containerd-proxy.sh
sudo ./setup-containerd-proxy.sh
```

---

## بررسی وضعیت

### روی Master Node:

```bash
# بررسی nodes
kubectl get nodes

# بررسی Calico pods
kubectl get pods -n calico-system
kubectl get pods -n tigera-operator-system

# بررسی logs در صورت مشکل
kubectl logs -n calico-system -l k8s-app=calico-node
```

---

## استفاده از Registry برای Images جدید

### روی سرور هلند:

```bash
# دانلود و push یک image جدید با proxychains
proxychains docker pull docker.io/nginx:latest
docker tag docker.io/nginx:latest 127.0.0.1:5000/nginx:latest
docker push 127.0.0.1:5000/nginx:latest
```

### استفاده در Kubernetes:

```yaml
# در Deployment یا Pod spec
# استفاده از localhost:5000 (از طریق SSH tunnel)
spec:
  containers:
    - name: nginx
      image: 127.0.0.1:5000/nginx:latest
```

---

## Troubleshooting سریع

### مشکل: containerd نمی‌تواند image pull کند

```bash
# بررسی تنظیمات
sudo containerd config dump | grep -A 10 registry

# تست دستی
sudo crictl pull 141.11.25.11:5000/alpine:latest
```

### مشکل: Calico pods در ImagePullBackOff

```bash
# بررسی events
kubectl get events -n calico-system --sort-by='.lastTimestamp'

# بررسی describe
kubectl describe pod <pod-name> -n calico-system
```

### مشکل: دسترسی به Registry

```bash
# بررسی SSH tunnel
sudo systemctl status registry-tunnel.service

# تست از Master Node (از طریق SSH tunnel)
curl http://127.0.0.1:5000/v2/

# اگر tunnel برقرار نیست، راه‌اندازی کنید:
./setup-ssh-tunnel.sh
```

---

## نکات مهم

1. ✅ **مهم**: SSH tunnel باید روی همه Nodes راه‌اندازی شود
2. ✅ Registry فقط روی localhost در دسترس است (از طریق SSH tunnel)
3. ✅ نیازی به باز کردن پورت جدید روی سرور هلند نیست
4. ✅ از proxychains برای دسترسی به اینترنت استفاده می‌شود
5. ✅ Registry محلی insecure است (برای production از TLS استفاده کنید)
6. ✅ به طور منظم images را update کنید

---

<div align="center">

[↑ بازگشت به بالا](#راهنمای-سریع-تنظیمات-proxy-و-نصب-calico) | [← بازگشت به صفحه اصلی](Home) | [راهنمای کامل](Kubernetes-Proxy-Setup)

</div>

