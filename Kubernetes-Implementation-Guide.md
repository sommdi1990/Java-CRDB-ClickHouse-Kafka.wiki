# راهنمای فنی پیاده‌سازی Kubernetes - قدم به قدم

<div align="right">

[← بازگشت به صفحه اصلی](Home) | [پروپوزال Kubernetes](Proposal-Kubernetes) | [لینک‌های مفید](References)

</div>

---

## فهرست مطالب

0. [تنظیمات Proxy و اینترنت (قبل از شروع)](#0-تنظیمات-proxy-و-اینترنت-قبل-از-شروع) ⭐
1. [پیش‌نیازها و آماده‌سازی](#1-پیشنیازها-و-آمادهسازی)
2. [نصب و راه‌اندازی VMware ESXi 8](#2-نصب-و-راهاندازی-vmware-esxi-8)
3. [نصب Rocky Linux 10 روی VMها](#3-نصب-rocky-linux-10-روی-vmها)
4. [راه‌اندازی Kubernetes Cluster](#4-راهاندازی-kubernetes-cluster)
5. [نصب CNI Plugin و Networking](#5-نصب-cni-plugin-و-networking)
6. [نصب Ingress Controller](#6-نصب-ingress-controller)
7. [راه‌اندازی Monitoring Stack](#7-راهاندازی-monitoring-stack)
8. [Deploy Backend Services](#8-deploy-backend-services)
9. [Deploy Frontend Services](#9-deploy-frontend-services)
10. [Deploy Databases](#10-deploy-databases)
11. [Deploy Messaging (Kafka/Redpanda)](#11-deploy-messaging-kafkaredpanda)
12. [راه‌اندازی Infrastructure Tools](#12-راهاندازی-infrastructure-tools)
13. [راه‌اندازی Security و RBAC](#13-راهاندازی-security-و-rbac)
14. [راه‌اندازی Backup و Disaster Recovery](#14-راهاندازی-backup-و-disaster-recovery)
15. [تنظیمات Port و Networking](#15-تنظیمات-port-و-networking)
16. [بهینه‌سازی و Performance Tuning](#16-بهینهسازی-و-performance-tuning)

---

## ⚠ نکات مهم و راهنمای استفاده

**قبل از شروع، حتماً بخش 0 (تنظیمات Proxy) را مطالعه کنید.**

### مشخصات سرورها

- **سرور هلند (141.11.25.11:111)**:
    - اینترنت آزاد و استیبل
    - دانلود مستقیم images (بدون proxychains)
    - Docker Registry روی localhost:5000
    - فقط پورت SSH (111) باز است

- **سرور ایران (Nodes)**:
    - اینترنت محدود و غیر استیبل
    - استفاده از proxychains برای دسترسی به اینترنت
    - استفاده از socat برای HTTP proxy
    - SSH tunnel برای دسترسی به Registry سرور هلند

### راهنمای خواندن دستورات

در تمام دستورات، مشخص شده که:

- **روی سرور هلند**: دستورات باید روی سرور هلند (141.11.25.11) اجرا شوند
- **روی سرور ایران**: دستورات باید روی یکی از Nodes در سرور ایران اجرا شوند
    - **Master Node (k8s-master)**: برای دستورات kubectl و مدیریت cluster
    - **Worker Node (k8s-worker1, k8s-worker2)**: برای join کردن به cluster
    - **Management Node (k8s-management)**: برای ابزارهای مدیریتی مثل Helm

### استفاده از proxychains

وقتی می‌بینید `proxychains` قبل از یک دستور، یعنی:

- دستور روی **سرور ایران** اجرا می‌شود
- نیاز به دسترسی به اینترنت دارد
- از طریق proxy سرور هلند به اینترنت متصل می‌شود

مثال:

```bash
# روی Master Node (سرور ایران)
proxychains kubectl apply -f https://...
```

---

## 0. تنظیمات Proxy و اینترنت (قبل از شروع)

**⚠ مهم**: این بخش باید قبل از هر چیز دیگری انجام شود.

### 0.1. معماری Proxy

- **سرور هلند (141.11.25.11:111)**: اینترنت آزاد و استیبل
- **سرور ایران (Nodes)**: اینترنت محدود و غیر استیبل
- **Proxy**: از ایران به هلند (141.11.25.11:1080)

برای جزئیات کامل به [راهنمای تنظیمات Proxy](Kubernetes-Proxy-Setup) مراجعه کنید.

### 0.2. تنظیمات اولیه Proxy روی سرور ایران

**روش 1: استفاده از اسکریپت (توصیه می‌شود)**

```bash
# روی همه Nodes (سرور ایران): k8s-master, k8s-worker1, k8s-worker2, k8s-management
# کپی کردن اسکریپت
scp scripts/setup-proxy-iran.sh user@k8s-master:~/

# اجرای اسکریپت
chmod +x setup-proxy-iran.sh
sudo ./setup-proxy-iran.sh
```

**روش 2: تنظیمات دستی**

```bash
# روی همه Nodes (سرور ایران): k8s-master, k8s-worker1, k8s-worker2, k8s-management

# نصب proxychains و socat
sudo dnf install -y proxychains-ng socat

# تنظیمات proxychains برای اتصال به سرور هلند
sudo cp /etc/proxychains.conf /etc/proxychains.conf.bak
cat <<EOF | sudo tee -a /etc/proxychains.conf
# SOCKS5 Proxy برای دسترسی به اینترنت از طریق سرور هلند
socks5 141.11.25.11 1080
EOF

# راه‌اندازی socat برای تبدیل SOCKS5 به HTTP
# برای برنامه‌هایی که نیاز به HTTP proxy دارند (مثل dnf)
nohup socat TCP-LISTEN:8123,fork SOCKS4A:141.11.25.11:141.11.25.11:1080,socksport=1080 > /tmp/socat.log 2>&1 &

# تست اتصال
proxychains curl -I https://www.google.com
```

### 0.3. تنظیمات Proxy برای dnf/yum

```bash
# روی همه Nodes (سرور ایران)
# تنظیمات proxy برای dnf (استفاده از socat که HTTP proxy می‌دهد)
sudo mkdir -p /etc/dnf
cat <<EOF | sudo tee /etc/dnf/proxy.conf
proxy=http://127.0.0.1:8123
EOF

# تست
sudo dnf makecache
```

### 0.4. راه‌اندازی Registry روی سرور هلند

```bash
# روی سرور هلند (141.11.25.11:111)
# این بخش باید قبل از نصب Kubernetes انجام شود

# برای جزئیات کامل به راهنمای Proxy مراجعه کنید:
# [راهنمای تنظیمات Proxy](Kubernetes-Proxy-Setup)

# خلاصه:
# 1. راه‌اندازی Docker Registry روی localhost:5000
# 2. دانلود Kubernetes images و push به Registry
# 3. راه‌اندازی SSH tunnel از سرور ایران به Registry
```

---

## 1. پیش‌نیازها و آماده‌سازی

### 1.1. الزامات سخت‌افزاری

#### سرور فیزیکی 1

- **RAM**: 64GB
- **CPU**: حداقل 8 cores (16 threads توصیه می‌شود)
- **Storage**: حداقل 1TB SSD (برای OS و VM storage)
- **Network**: حداقل 2x 1Gbps NIC (10Gbps توصیه می‌شود)
- **iDRAC/iLO**: برای مدیریت از راه دور

#### سرور فیزیکی 2

- **RAM**: 64GB
- **CPU**: حداقل 8 cores (16 threads توصیه می‌شود)
- **Storage**: حداقل 1TB SSD (برای OS و VM storage)
- **Network**: حداقل 2x 1Gbps NIC (10Gbps توصیه می‌شود)
- **iDRAC/iLO**: برای مدیریت از راه دور

### 1.2. الزامات نرم‌افزاری

- **VMware ESXi 8.0**: مجازی‌سازی
- **Rocky Linux 10**: سیستم عامل پایه
- **Kubernetes**: نسخه 1.28+ (آخرین نسخه stable)
- **Container Runtime**: containerd یا CRI-O
- **CNI Plugin**: Calico یا Flannel
- **Helm**: نسخه 3.12+

### 1.3. الزامات شبکه

- **Network Connectivity**: اتصال پایدار بین دو سرور
- **DNS**: DNS server برای name resolution
- **Load Balancer**: MetalLB یا external load balancer
- **VPN Gateway**: برای دسترسی امن از راه دور

### 1.4. آماده‌سازی اولیه

#### 1.4.1. تنظیمات BIOS/UEFI

```bash
# فعال‌سازی Virtualization
- Intel VT-x / AMD-V: Enabled
- Hyper-Threading: Enabled
- NUMA: Enabled (در صورت پشتیبانی)
```

#### 1.4.2. تنظیمات iDRAC/iLO

```bash
# تنظیم IP Static برای iDRAC/iLO
- IP Address: 192.168.1.10 (سرور 1)
- IP Address: 192.168.1.11 (سرور 2)
- Subnet Mask: 255.255.255.0
- Gateway: 192.168.1.1
- DNS: 8.8.8.8, 8.8.4.4
```

---

## 2. نصب و راه‌اندازی VMware ESXi 8

### 2.1. نصب ESXi از راه دور

#### 2.1.1. دسترسی به iDRAC/iLO

1. اتصال به iDRAC/iLO از طریق مرورگر: `https://192.168.1.10`
2. Login با credentials
3. دسترسی به Remote Console (KVM over IP)

#### 2.1.2. Mount ISO ESXi

1. در iDRAC/iLO، به بخش **Virtual Media** بروید
2. **Mount ISO** را انتخاب کنید
3. ISO VMware ESXi 8.0 را mount کنید

#### 2.1.3. Boot از ISO

1. در Remote Console، VM را **Power On** کنید
2. Boot از Virtual Media را انتخاب کنید
3. نصب ESXi را شروع کنید

#### 2.1.4. نصب ESXi

```bash
# مراحل نصب ESXi
1. انتخاب Keyboard Layout
2. تایید License Agreement
3. انتخاب Disk برای نصب
4. تنظیم Root Password
5. تنظیم Network Configuration:
   - IP Address: 192.168.1.20 (سرور 1)
   - IP Address: 192.168.1.21 (سرور 2)
   - Subnet Mask: 255.255.255.0
   - Gateway: 192.168.1.1
   - DNS: 8.8.8.8, 8.8.4.4
6. تایید و شروع نصب
```

### 2.2. تنظیمات اولیه ESXi

#### 2.2.1. دسترسی به ESXi

```bash
# دسترسی از طریق vSphere Client یا Web Client
URL: https://192.168.1.20 (سرور 1)
URL: https://192.168.1.21 (سرور 2)
Username: root
Password: [password set during installation]
```

#### 2.2.2. تنظیمات Storage

```bash
# در vSphere Client
1. به بخش Storage بروید
2. Datastore جدید ایجاد کنید
3. نام: datastore1
4. Type: VMFS 6
```

#### 2.2.3. تنظیمات Network

```bash
# در vSphere Client
1. به بخش Networking بروید
2. Virtual Switch ایجاد کنید:
   - Name: vSwitch0
   - Type: Standard Switch
3. Port Group ایجاد کنید:
   - Name: VM Network
   - VLAN ID: (در صورت نیاز)
```

---

## 3. نصب Rocky Linux 10 روی VMها

### 3.1. ایجاد VM Template

#### 3.1.1. ایجاد VM برای Template

```bash
# در vSphere Client
1. Right-click روی ESXi Host
2. New Virtual Machine
3. Configuration:
   - Name: rocky-linux-10-template
   - Compatibility: ESXi 8.0
   - Guest OS: Linux
   - Version: Red Hat Enterprise Linux 10 (64-bit)
4. Storage:
   - Datastore: datastore1
   - Disk: 50GB (Thin Provision)
5. Network:
   - Adapter: VMXNET3
   - Network: VM Network
6. CPU: 2 vCPU
7. Memory: 4GB RAM
```

#### 3.1.2. نصب Rocky Linux 10

```bash
# Mount ISO Rocky Linux 10
1. در vSphere Client، VM را انتخاب کنید
2. به بخش CD/DVD بروید
3. ISO Rocky Linux 10 را mount کنید
4. VM را Power On کنید
5. Boot از CD/DVD را انتخاب کنید
```

#### 3.1.3. نصب OS

```bash
# مراحل نصب Rocky Linux 10
1. انتخاب Language: English (یا Persian)
2. Installation Summary:
   - Keyboard: English (US)
   - Language Support: English, Persian
   - Time & Date: Asia/Tehran
   - Installation Source: Local media
   - Software Selection: Minimal Install (یا Server)
   - Installation Destination: 
     - Automatic partitioning (یا Custom)
     - /boot: 1GB
     - /: باقی فضا
     - Swap: 4GB (در صورت نیاز)
3. Network & Host Name:
   - Hostname: rocky-linux-10-template
   - Network: Enable
   - IPv4 Settings: Manual
     - Address: 192.168.1.100
     - Netmask: 255.255.255.0
     - Gateway: 192.168.1.1
     - DNS: 8.8.8.8, 8.8.4.4
4. Root Password: تنظیم password قوی
5. User Creation: ایجاد user با sudo access
6. شروع نصب
```

#### 3.1.4. تنظیمات پس از نصب

```bash
# Login به VM
ssh root@192.168.1.100

# Update system
dnf update -y

# نصب ابزارهای پایه
dnf install -y vim git curl wget net-tools htop

# تنظیمات Firewall
firewall-cmd --permanent --add-service=ssh
firewall-cmd --reload

# تنظیمات SELinux (در صورت نیاز)
# setenforce 0  # برای testing
# یا تنظیم SELinux به permissive mode
```

#### 3.1.5. ایجاد Template

```bash
# در vSphere Client
1. VM را Shutdown کنید
2. Right-click روی VM
3. Template > Convert to Template
4. نام: rocky-linux-10-template
```

### 3.2. ایجاد VMها از Template

#### 3.2.1. VM Master Node (سرور 1)

```bash
# در vSphere Client
1. Right-click روی Template
2. Deploy Virtual Machine from Template
3. Configuration:
   - Name: k8s-master
   - Location: سرور 1 ESXi
   - CPU: 4 vCPU
   - Memory: 16GB RAM
   - Disk: 100GB
4. Customize:
   - Hostname: k8s-master
   - IP Address: 192.168.1.30
   - Netmask: 255.255.255.0
   - Gateway: 192.168.1.1
   - DNS: 8.8.8.8, 8.8.4.4
5. Power On VM
```

#### 3.2.2. VM Worker Node 1 (سرور 1)

```bash
# در vSphere Client
1. Right-click روی Template
2. Deploy Virtual Machine from Template
3. Configuration:
   - Name: k8s-worker1
   - Location: سرور 1 ESXi
   - CPU: 8 vCPU
   - Memory: 32GB RAM
   - Disk: 200GB
4. Customize:
   - Hostname: k8s-worker1
   - IP Address: 192.168.1.31
   - Netmask: 255.255.255.0
   - Gateway: 192.168.1.1
   - DNS: 8.8.8.8, 8.8.4.4
5. Power On VM
```

#### 3.2.3. VM Worker Node 2 (سرور 2)

```bash
# در vSphere Client
1. Right-click روی Template
2. Deploy Virtual Machine from Template
3. Configuration:
   - Name: k8s-worker2
   - Location: سرور 2 ESXi
   - CPU: 8 vCPU
   - Memory: 32GB RAM
   - Disk: 200GB
4. Customize:
   - Hostname: k8s-worker2
   - IP Address: 192.168.1.32
   - Netmask: 255.255.255.0
   - Gateway: 192.168.1.1
   - DNS: 8.8.8.8, 8.8.4.4
5. Power On VM
```

#### 3.2.4. VM Management (سرور 2)

```bash
# در vSphere Client
1. Right-click روی Template
2. Deploy Virtual Machine from Template
3. Configuration:
   - Name: k8s-management
   - Location: سرور 2 ESXi
   - CPU: 4 vCPU
   - Memory: 8GB RAM
   - Disk: 100GB
4. Customize:
   - Hostname: k8s-management
   - IP Address: 192.168.1.33
   - Netmask: 255.255.255.0
   - Gateway: 192.168.1.1
   - DNS: 8.8.8.8, 8.8.4.4
5. Power On VM
```

---

## 4. راه‌اندازی Kubernetes Cluster

### 4.1. تنظیمات اولیه (همه Nodes)

#### 4.1.1. غیرفعال کردن Swap

```bash
# روی همه Nodes
sudo swapoff -a
sudo sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab
```

#### 4.1.2. تنظیمات Kernel

```bash
# روی همه Nodes
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sudo sysctl --system
```

#### 4.1.3. تنظیمات Firewall

```bash
# روی همه Nodes
sudo firewall-cmd --permanent --add-port=6443/tcp
sudo firewall-cmd --permanent --add-port=2379-2380/tcp
sudo firewall-cmd --permanent --add-port=10250/tcp
sudo firewall-cmd --permanent --add-port=10251/tcp
sudo firewall-cmd --permanent --add-port=10252/tcp
sudo firewall-cmd --permanent --add-port=10255/tcp
sudo firewall-cmd --permanent --add-port=30000-32767/tcp
sudo firewall-cmd --reload
```

### 4.2. نصب Container Runtime (containerd)

#### 4.2.1. نصب containerd

```bash
# روی همه Nodes (سرور ایران)
# استفاده از proxychains برای دسترسی به repository
proxychains sudo dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
proxychains sudo dnf install -y containerd.io

sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml

# تنظیم SystemdCgroup
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

sudo systemctl restart containerd
sudo systemctl enable containerd
```

### 4.3. نصب kubeadm, kubelet, kubectl

#### 4.3.1. اضافه کردن Kubernetes Repository

```bash
# روی همه Nodes (سرور ایران)
# استفاده از proxychains برای دسترسی به repository
proxychains cat <<EOF | sudo tee /etc/yum.repos.d/kubernetes.repo
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.28/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.28/rpm/repodata/repomd.xml.key
EOF

proxychains sudo dnf install -y kubelet kubeadm kubectl --disableexcludes=kubernetes
sudo systemctl enable --now kubelet
```

### 4.4. Initialize Master Node

#### 4.4.1. Initialize Cluster

**⚠ مهم**: قبل از initialize، باید images را از سرور هلند آماده کنید.

**روش 1: استفاده از Registry محلی (توصیه می‌شود)**

```bash
# مرحله 1: روی سرور هلند - دانلود images
# (به بخش 0.4 مراجعه کنید)

# مرحله 2: روی Master Node (سرور ایران) - راه‌اندازی SSH tunnel
ssh -f -N -L 5000:127.0.0.1:5000 -p 111 user@141.11.25.11

# مرحله 3: روی Master Node - Initialize با استفاده از Registry محلی
sudo kubeadm init \
  --pod-network-cidr=10.244.0.0/16 \
  --apiserver-advertise-address=192.168.1.30 \
  --control-plane-endpoint=192.168.1.30:6443 \
  --image-repository=127.0.0.1:5000/k8s

# خروجی شامل join command برای worker nodes است
# این command را ذخیره کنید
```

**روش 2: استفاده از proxychains (اگر Registry آماده نیست)**

```bash
# روی Master Node (سرور ایران)
# Pull همه images لازم با proxychains
proxychains sudo kubeadm config images pull \
  --image-repository registry.aliyuncs.com/google_containers \
  --kubernetes-version v1.35.0 \
  --cri-socket unix:///var/run/containerd/containerd.sock

proxychains sudo kubeadm init \
  --pod-network-cidr=10.244.0.0/16 \
  --apiserver-advertise-address=192.168.1.30 \
  --control-plane-endpoint=192.168.1.30:6443 \
  --image-repository registry.aliyuncs.com/google_containers \
  --kubernetes-version v1.35.0
```

#### 4.4.2. تنظیم kubeconfig

```bash
# روی Master Node (سرور ایران)
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
```

#### 4.4.3. بررسی Status

```bash
# روی Master Node (سرور ایران)
kubectl get nodes
# باید Master Node را با status NotReady ببینید (تا CNI plugin نصب نشود)
```

### 4.5. Join Worker Nodes

#### 4.5.1. Join Worker Node 1

```bash
# روی Worker Node 1 (سرور ایران - k8s-worker1)
# راه‌اندازی SSH tunnel (اگر هنوز راه‌اندازی نشده)
ssh -f -N -L 5000:127.0.0.1:5000 -p 111 user@141.11.25.11

# از join command که از master node دریافت کردید استفاده کنید
sudo kubeadm join 192.168.1.30:6443 --token <token> --discovery-token-ca-cert-hash sha256:<hash>
```

#### 4.5.2. Join Worker Node 2

```bash
# روی Worker Node 2 (سرور ایران - k8s-worker2)
# راه‌اندازی SSH tunnel (اگر هنوز راه‌اندازی نشده)
ssh -f -N -L 5000:127.0.0.1:5000 -p 111 user@141.11.25.11

# از join command که از master node دریافت کردید استفاده کنید
sudo kubeadm join 192.168.1.30:6443 --token <token> --discovery-token-ca-cert-hash sha256:<hash>
```

#### 4.5.3. بررسی Nodes

```bash
# روی Master Node (سرور ایران)
kubectl get nodes
# باید همه nodes را ببینید (هنوز NotReady هستند تا CNI plugin نصب شود)
```

---

## 5. نصب CNI Plugin و Networking

### 5.1. نصب Flannel (ساده و سبک)

#### 5.1.1. نصب Flannel

```bash
# روی Master Node (سرور ایران)
# استفاده از proxychains برای دانلود manifest
proxychains kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```

#### 5.1.2. بررسی Status

```bash
# روی Master Node (سرور ایران)
kubectl get pods -n kube-flannel
# باید همه pods Running باشند

kubectl get nodes
# باید همه nodes Ready باشند
```

### 5.2. نصب Calico (با Network Policy) ⭐ توصیه می‌شود

**⚠ مهم**: برای نصب Calico با استفاده از Registry محلی، به [راهنمای تنظیمات Proxy](Kubernetes-Proxy-Setup) مراجعه کنید.

#### 5.2.1. نصب Calico (روش 1: استفاده از Registry محلی - توصیه می‌شود)

```bash
# مرحله 1: روی سرور هلند - دانلود images و راه‌اندازی Registry
# (به راهنمای Proxy مراجعه کنید)

# مرحله 2: روی Master Node (سرور ایران) - کپی manifests
scp -P 111 user@141.11.25.11:/opt/registry/manifests/calico/*.yaml ~/calico-setup/

# مرحله 3: روی Master Node - نصب Calico
cd ~/calico-setup
kubectl create -f tigera-operator.yaml
kubectl create -f custom-resources.yaml
```

#### 5.2.2. نصب Calico (روش 2: استفاده از proxychains)

```bash
# روی Master Node (سرور ایران)
# استفاده از proxychains برای دانلود manifests
proxychains kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/tigera-operator.yaml
proxychains kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.26.1/manifests/custom-resources.yaml
```

#### 5.2.3. بررسی Status

```bash
# روی Master Node (سرور ایران)
kubectl get pods -n calico-system
# باید همه pods Running باشند

kubectl get pods -n tigera-operator-system
# باید operator running باشد

kubectl get nodes
# باید همه nodes Ready باشند
```

---

## 6. نصب Ingress Controller

### 6.1. نصب Nginx Ingress Controller

#### 6.1.1. نصب با kubectl

```bash
# روی Master Node
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml
```

#### 6.1.2. نصب با Helm (توصیه می‌شود)

```bash
# روی Management Node
# نصب Helm (بخش بعدی)
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.type=NodePort \
  --set controller.service.nodePorts.http=30080 \
  --set controller.service.nodePorts.https=30443
```

#### 6.1.3. بررسی Status

```bash
# روی Master Node
kubectl get pods -n ingress-nginx
kubectl get svc -n ingress-nginx
```

---

## 7. راه‌اندازی Monitoring Stack

### 7.1. نصب Helm

#### 7.1.1. نصب Helm روی Management Node

```bash
# روی Management Node (سرور ایران - k8s-management)
# استفاده از proxychains برای دانلود
proxychains curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

helm version
```

#### 7.1.2. اضافه کردن Helm Repositories

```bash
# روی Management Node (سرور ایران)
# استفاده از proxychains برای دسترسی به repositories
proxychains helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
proxychains helm repo add grafana https://grafana.github.io/helm-charts
proxychains helm repo update
```

### 7.2. نصب Prometheus Operator

#### 7.2.1. نصب Prometheus Stack

```bash
# روی Management Node (سرور ایران)
# Helm از proxychains استفاده نمی‌کند، باید images از Registry محلی باشند
# یا از --set برای استفاده از Registry محلی استفاده کنید
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace \
  --set prometheus.prometheusSpec.retention=30d \
  --set grafana.adminPassword=admin \
  --set prometheus.service.type=NodePort \
  --set prometheus.service.nodePort=30090 \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30091 \
  --set global.imageRegistry=127.0.0.1:5000
```

#### 7.2.2. بررسی Status

```bash
# روی Master Node
kubectl get pods -n monitoring
kubectl get svc -n monitoring
```

#### 7.2.3. دسترسی به Grafana

```bash
# روی Management Node
# Port forward
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

# یا از طریق NodePort
# http://192.168.1.33:30091
# Username: admin
# Password: admin
```

### 7.3. نصب Metrics Server

#### 7.3.1. نصب Metrics Server

```bash
# روی Master Node (سرور ایران)
# استفاده از proxychains برای دانلود manifest
proxychains kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

#### 7.3.2. بررسی Status

```bash
# روی Master Node (سرور ایران)
kubectl get pods -n kube-system | grep metrics-server
kubectl top nodes
```

---

## 8. Deploy Backend Services

### 8.1. ایجاد Namespaces

#### 8.1.1. ایجاد Namespaces برای Environments

```bash
# روی Master Node (سرور ایران)
kubectl create namespace dev
kubectl create namespace stage
kubectl create namespace production
kubectl create namespace infrastructure
```

### 8.2. Deploy Infrastructure Service

#### 8.2.1. ایجاد ConfigMap

```bash
# روی Master Node (سرور ایران)
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: ConfigMap
metadata:
  name: infrastructure-config
  namespace: production
data:
  database_url: "jdbc:postgresql://cockroachdb.production.svc.cluster.local:26257/app_db"
  log_level: "INFO"
  spring_profiles_active: "production"
EOF
```

#### 8.2.2. ایجاد Secret

```bash
# روی Master Node
kubectl create secret generic infrastructure-secrets \
  --namespace=production \
  --from-literal=database_password='your-secure-password' \
  --from-literal=jwt_secret='your-jwt-secret'
```

#### 8.2.3. ایجاد Deployment

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: infrastructure-service
  namespace: production
  labels:
    app: infrastructure-service
    env: production
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: infrastructure-service
  template:
    metadata:
      labels:
        app: infrastructure-service
        env: production
    spec:
      containers:
        - name: infrastructure-service
          image: registry.example.com/infrastructure-service:v1.0.0
          imagePullPolicy: Always
          ports:
            - containerPort: 8080
              name: http
          env:
            - name: SPRING_PROFILES_ACTIVE
              value: "production"
            - name: DATABASE_URL
              valueFrom:
                configMapKeyRef:
                  name: infrastructure-config
                  key: database_url
            - name: DATABASE_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: infrastructure-secrets
                  key: database_password
          resources:
            requests:
              cpu: 1000m
              memory: 1Gi
            limits:
              cpu: 2000m
              memory: 2Gi
          livenessProbe:
            httpGet:
              path: /actuator/health/liveness
              port: 8080
            initialDelaySeconds: 60
            periodSeconds: 10
            timeoutSeconds: 5
            failureThreshold: 3
          readinessProbe:
            httpGet:
              path: /actuator/health/readiness
              port: 8080
            initialDelaySeconds: 30
            periodSeconds: 5
            timeoutSeconds: 3
            failureThreshold: 3
          startupProbe:
            httpGet:
              path: /actuator/health/readiness
              port: 8080
            initialDelaySeconds: 10
            periodSeconds: 10
            timeoutSeconds: 3
            failureThreshold: 30
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
            - weight: 100
              podAffinityTerm:
                labelSelector:
                  matchExpressions:
                    - key: app
                      operator: In
                      values:
                        - infrastructure-service
                topologyKey: kubernetes.io/hostname
EOF
```

#### 8.2.4. ایجاد Service

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Service
metadata:
  name: infrastructure-service
  namespace: production
spec:
  selector:
    app: infrastructure-service
  ports:
    - protocol: TCP
      port: 80
      targetPort: 8080
  type: ClusterIP
EOF
```

#### 8.2.5. ایجاد HPA (Horizontal Pod Autoscaler)

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: infrastructure-service-hpa
  namespace: production
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: infrastructure-service
  minReplicas: 3
  maxReplicas: 10
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70
    - type: Resource
      resource:
        name: memory
        target:
          type: Utilization
          averageUtilization: 80
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 300
      policies:
        - type: Percent
          value: 50
          periodSeconds: 60
    scaleUp:
      stabilizationWindowSeconds: 0
      policies:
        - type: Percent
          value: 100
          periodSeconds: 15
        - type: Pods
          value: 2
          periodSeconds: 15
      selectPolicy: Max
EOF
```

### 8.3. Deploy سایر Backend Services

#### 8.3.1. استفاده از Helm Charts (توصیه می‌شود)

```bash
# روی Management Node
# ایجاد Helm Chart برای هر service
helm create infrastructure-service
helm create workflow-service
helm create report-manager-service
# ... و غیره

# Deploy با Helm
helm install infrastructure-service ./infrastructure-service \
  --namespace production \
  --set image.tag=v1.0.0 \
  --set replicaCount=3
```

---

## 9. Deploy Frontend Services

### 9.1. Deploy Frontend (React)

#### 9.1.1. ایجاد Deployment

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
  namespace: production
  labels:
    app: frontend
    env: production
spec:
  replicas: 3
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
        env: production
    spec:
      containers:
        - name: frontend
          image: registry.example.com/frontend:v1.0.0
          ports:
            - containerPort: 80
              name: http
          env:
            - name: API_URL
              value: "http://gateway-ui.production.svc.cluster.local"
          resources:
            requests:
              cpu: 100m
              memory: 128Mi
            limits:
              cpu: 500m
              memory: 512Mi
          livenessProbe:
            httpGet:
              path: /
              port: 80
            initialDelaySeconds: 30
            periodSeconds: 10
          readinessProbe:
            httpGet:
              path: /
              port: 80
            initialDelaySeconds: 10
            periodSeconds: 5
EOF
```

#### 9.1.2. ایجاد Service

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Service
metadata:
  name: frontend
  namespace: production
spec:
  selector:
    app: frontend
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
  type: ClusterIP
EOF
```

---

## 10. Deploy Databases

### 10.1. Deploy CockroachDB

#### 10.1.1. ایجاد StatefulSet

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Service
metadata:
  name: cockroachdb-public
  namespace: production
  labels:
    app: cockroachdb
spec:
  ports:
    - port: 26257
      targetPort: 26257
      name: grpc
    - port: 8080
      targetPort: 8080
      name: http
  clusterIP: None
  selector:
    app: cockroachdb
---
apiVersion: v1
kind: Service
metadata:
  name: cockroachdb
  namespace: production
  labels:
    app: cockroachdb
spec:
  ports:
    - port: 26257
      targetPort: 26257
      name: grpc
  selector:
    app: cockroachdb
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: cockroachdb
  namespace: production
spec:
  serviceName: cockroachdb-public
  replicas: 3
  selector:
    matchLabels:
      app: cockroachdb
  template:
    metadata:
      labels:
        app: cockroachdb
    spec:
      containers:
        - name: cockroachdb
          image: cockroachdb/cockroach:v23.1.0
          ports:
            - containerPort: 26257
              name: grpc
            - containerPort: 8080
              name: http
          command:
            - /cockroach/cockroach
            - start
            - --join
            - cockroachdb-public
            - --advertise-addr
            - \$(hostname).cockroachdb-public
            - --http-addr
            - 0.0.0.0
            - --cache
            - 25%
            - --max-sql-memory
            - 25%
          resources:
            requests:
              cpu: 2000m
              memory: 4Gi
            limits:
              cpu: 4000m
              memory: 8Gi
          volumeMounts:
            - name: datadir
              mountPath: /cockroach/cockroach-data
          livenessProbe:
            httpGet:
              path: /health?ready=1
              port: 8080
            initialDelaySeconds: 10
            periodSeconds: 5
          readinessProbe:
            httpGet:
              path: /health?ready=1
              port: 8080
            initialDelaySeconds: 10
            periodSeconds: 5
  volumeClaimTemplates:
    - metadata:
        name: datadir
      spec:
        accessModes:
          - ReadWriteOnce
        resources:
          requests:
            storage: 100Gi
        storageClassName: standard
EOF
```

### 10.2. Deploy ClickHouse

#### 10.2.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add clickhouse https://clickhouse.com/docs/en/operations/kubernetes/clickhouse-operator
helm repo update

helm install clickhouse clickhouse/clickhouse-operator \
  --namespace production \
  --set replicaCount=3
```

### 10.3. Deploy Redis

#### 10.3.1. ایجاد Deployment

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: redis
  namespace: production
spec:
  replicas: 3
  selector:
    matchLabels:
      app: redis
  template:
    metadata:
      labels:
        app: redis
    spec:
      containers:
        - name: redis
          image: redis:7-alpine
          ports:
            - containerPort: 6379
              name: redis
          command:
            - redis-server
            - --appendonly yes
            - --requirepass \$(REDIS_PASSWORD)
          env:
            - name: REDIS_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: redis-secrets
                  key: password
          resources:
            requests:
              cpu: 500m
              memory: 1Gi
            limits:
              cpu: 1000m
              memory: 2Gi
          volumeMounts:
            - name: redis-data
              mountPath: /data
      volumes:
        - name: redis-data
          persistentVolumeClaim:
            claimName: redis-pvc
---
apiVersion: v1
kind: Service
metadata:
  name: redis
  namespace: production
spec:
  selector:
    app: redis
  ports:
    - protocol: TCP
      port: 6379
      targetPort: 6379
  type: ClusterIP
EOF
```

---

## 11. Deploy Messaging (Kafka/Redpanda)

### 11.1. Deploy Redpanda (توصیه می‌شود)

#### 11.1.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add redpanda https://charts.redpanda.com
helm repo update

helm install redpanda redpanda/redpanda \
  --namespace production \
  --set statefulset.replicas=3 \
  --set storage.size=200Gi
```

### 11.2. Deploy Kafka (جایگزین)

#### 11.2.1. استفاده از Strimzi Operator

```bash
# روی Master Node
kubectl create namespace kafka
kubectl apply -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka

# ایجاد Kafka Cluster
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: Kafka
metadata:
  name: my-cluster
  namespace: production
spec:
  kafka:
    replicas: 3
    listeners:
      - name: plain
        port: 9092
        type: internal
        tls: false
    storage:
      type: jbod
      volumes:
        - id: 0
          type: persistent-claim
          size: 200Gi
          deleteClaim: false
  zookeeper:
    replicas: 3
    storage:
      type: persistent-claim
      size: 100Gi
      deleteClaim: false
EOF
```

---

## 12. راه‌اندازی Infrastructure Tools

### 12.1. Deploy Jira

#### 12.1.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add atlassian-data-center https://atlassian.github.io/data-center-helm-charts
helm repo update

helm install jira atlassian-data-center/jira \
  --namespace infrastructure \
  --set replicaCount=1 \
  --set database.type=postgresql \
  --set database.url=cockroachdb.production.svc.cluster.local:26257
```

### 12.2. Deploy Confluence

#### 12.2.1. استفاده از Helm Chart

```bash
# روی Management Node
helm install confluence atlassian-data-center/confluence \
  --namespace infrastructure \
  --set replicaCount=1 \
  --set database.type=postgresql \
  --set database.url=cockroachdb.production.svc.cluster.local:26257
```

### 12.3. Deploy Git Server (GitLab)

#### 12.3.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add gitlab https://charts.gitlab.io
helm repo update

helm install gitlab gitlab/gitlab \
  --namespace infrastructure \
  --set global.hosts.domain=git.example.com \
  --set certmanager-issuer.email=admin@example.com
```

### 12.4. Deploy CI/CD (Jenkins)

#### 12.4.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add jenkins https://charts.jenkins.io
helm repo update

helm install jenkins jenkins/jenkins \
  --namespace infrastructure \
  --set controller.serviceType=NodePort \
  --set controller.serviceNodePort=30092
```

### 12.5. Deploy File Management (Nextcloud)

#### 12.5.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add nextcloud https://nextcloud.github.io/helm/
helm repo update

helm install nextcloud nextcloud/nextcloud \
  --namespace infrastructure \
  --set persistence.size=500Gi
```

---

## 13. راه‌اندازی Security و RBAC

### 13.1. راه‌اندازی Keycloak

#### 13.1.1. استفاده از Helm Chart

```bash
# روی Management Node
helm repo add codecentric https://codecentric.github.io/helm-charts
helm repo update

helm install keycloak codecentric/keycloak \
  --namespace infrastructure \
  --set replicaCount=2 \
  --set postgresql.enabled=true
```

### 13.2. تنظیم RBAC

#### 13.2.1. ایجاد Role

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: production
  name: developer-role
rules:
  - apiGroups: [ "" ]
    resources: [ "pods", "services" ]
    verbs: [ "get", "list", "watch" ]
  - apiGroups: [ "apps" ]
    resources: [ "deployments" ]
    verbs: [ "get", "list", "create", "update" ]
EOF
```

#### 13.2.2. ایجاد RoleBinding

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developer-binding
  namespace: production
subjects:
  - kind: User
    name: developer@example.com
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: developer-role
  apiGroup: rbac.authorization.k8s.io
EOF
```

### 13.3. تنظیم Network Policies

#### 13.3.1. ایجاد Network Policy

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-network-policy
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
    - Ingress
    - Egress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: gateway-ui
      ports:
        - protocol: TCP
          port: 8080
  egress:
    - to:
        - podSelector:
            matchLabels:
              app: cockroachdb
      ports:
        - protocol: TCP
          port: 26257
EOF
```

---

## 14. راه‌اندازی Backup و Disaster Recovery

### 14.1. نصب Velero

#### 14.1.1. نصب Velero CLI

```bash
# روی Management Node
wget https://github.com/vmware-tanzu/velero/releases/download/v1.12.0/velero-v1.12.0-linux-amd64.tar.gz
tar -xzf velero-v1.12.0-linux-amd64.tar.gz
sudo mv velero-v1.12.0-linux-amd64/velero /usr/local/bin/
```

#### 14.1.2. نصب Velero در Cluster

```bash
# روی Management Node
# نیاز به S3-compatible storage
velero install \
  --provider aws \
  --plugins velero/velero-plugin-for-aws:v1.8.0 \
  --bucket my-backup-bucket \
  --secret-file ./credentials-velero \
  --use-volume-snapshots=false \
  --backup-location-config region=us-west-2
```

### 14.2. تنظیم Backup Schedule

#### 14.2.1. ایجاد Backup Schedule

```bash
# روی Management Node
velero schedule create daily-backup \
  --schedule="0 2 * * *" \
  --include-namespaces production,stage,dev \
  --ttl 720h0m0s
```

### 14.3. Database Backup Scripts

#### 14.3.1. CockroachDB Backup

```bash
# ایجاد CronJob برای CockroachDB backup
cat <<EOF | kubectl apply -f -
apiVersion: batch/v1
kind: CronJob
metadata:
  name: cockroachdb-backup
  namespace: production
spec:
  schedule: "0 2 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          containers:
            - name: backup
              image: cockroachdb/cockroach:v23.1.0
              command:
                - /cockroach/cockroach
                - dump
                - --host=cockroachdb.production.svc.cluster.local
                - --user=root
                - --insecure
                - --database=app_db
                - --format=sql
                - > /backup/cockroachdb-\$(date +%Y%m%d).sql
              volumeMounts:
                - name: backup-volume
                  mountPath: /backup
          volumes:
            - name: backup-volume
              persistentVolumeClaim:
                claimName: backup-pvc
          restartPolicy: OnFailure
EOF
```

---

## 15. تنظیمات Port و Networking

### 15.1. Port Allocation

#### 15.1.1. Service Ports

```yaml
# Backend Services
infrastructure-service: 8080
workflow-service: 8080
report-manager-service: 8080
gateway-ui: 8080
gateway-external: 8080
gateway-input: 8080

# Databases
cockroachdb: 26257 (grpc), 8080 (http)
clickhouse: 8123 (http), 9000 (native)
redis: 6379

# Messaging
kafka/redpanda: 9092
schema-registry: 8081

# Infrastructure Tools
jira: 8080
confluence: 8090
gitlab: 80, 443
jenkins: 8080
nextcloud: 80, 443
```

#### 15.1.2. Ingress Ports

```yaml
# HTTP: 80
# HTTPS: 443

# Dev Environment
dev-api.example.com: 80 -> gateway-ui.dev
dev-app.example.com: 80 -> frontend.dev

# Stage Environment
stage-api.example.com: 80 -> gateway-ui.stage
stage-app.example.com: 80 -> frontend.stage

# Production Environment
api.example.com: 443 -> gateway-ui.production
app.example.com: 443 -> frontend.production
```

### 15.2. Ingress Configuration

#### 15.2.1. ایجاد Ingress برای Production

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: production-ingress
  namespace: production
  annotations:
    kubernetes.io/ingress.class: nginx
    cert-manager.io/cluster-issuer: letsencrypt-prod
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
    nginx.ingress.kubernetes.io/force-ssl-redirect: "true"
    nginx.ingress.kubernetes.io/rate-limit: "100"
    nginx.ingress.kubernetes.io/rate-limit-window: "1m"
spec:
  tls:
    - hosts:
        - api.example.com
        - app.example.com
      secretName: production-tls
  rules:
    - host: api.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: gateway-ui
                port:
                  number: 80
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend
                port:
                  number: 80
EOF
```

---

## 16. بهینه‌سازی و Performance Tuning

### 16.1. Resource Optimization

#### 16.1.1. تنظیم ResourceQuota

```bash
# روی Master Node
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
  namespace: production
spec:
  hard:
    requests.cpu: "10"
    requests.memory: 20Gi
    limits.cpu: "20"
    limits.memory: 40Gi
EOF
```

### 16.2. Performance Tuning

#### 16.2.1. JVM Tuning برای Java Services

```yaml
# در Deployment
env:
  - name: JAVA_OPTS
    value: "-Xms1g -Xmx2g -XX:+UseG1GC -XX:MaxGCPauseMillis=200"
```

#### 16.2.2. Database Tuning

```yaml
# CockroachDB
--cache=25%
--max-sql-memory=25%

# ClickHouse
max_memory_usage: 10000000000
max_threads: 8
```

---

## نتیجه‌گیری

این راهنمای فنی، مراحل کامل راه‌اندازی یک خوشه Kubernetes یکپارچه را برای پروژه بزرگ بیمه شرح می‌دهد. با دنبال کردن این
مراحل، می‌توانید یک زیرساخت enterprise-grade ایجاد کنید که تمام نیازهای پروژه را پوشش می‌دهد.

**نکات مهم:**

- همیشه backup بگیرید قبل از تغییرات مهم
- تست کنید در محیط dev/stage قبل از production
- مانیتورینگ را فعال نگه دارید
- Security را جدی بگیرید

---

<div align="center">

[↑ بازگشت به بالا](#راهنمای-فنی-پیادهسازی-kubernetes---قدم-به-قدم) | [← بازگشت به صفحه اصلی](Home) | [پروپوزال Kubernetes](Proposal-Kubernetes) | [لینک‌های مفید](References)

</div>

