# Routing Configuration

<div align="right">

[← بازگشت به Nginx](Nginx-Home) | [← صفحه اصلی](Nginx-Home)

</div>

---

## هدف

Routing configuration در Nginx.

## Configuration

### Basic Routing

```nginx
server {
    listen 80;
    server_name example.com;
    
    location / {
        proxy_pass http://backend:8080;
    }
}
```

### API Routing

```nginx
location /api/ {
    proxy_pass http://api-gateway:8080;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
}
```

### Frontend Routing

```nginx
location / {
    root /usr/share/nginx/html;
    try_files $uri $uri/ /index.html;
}
```

### Upstream Configuration

```nginx
upstream backend {
    server backend1:8080;
    server backend2:8080;
    server backend3:8080;
}

server {
    location / {
        proxy_pass http://backend;
    }
}
```

### SSL/TLS Configuration

```nginx
server {
    listen 443 ssl;
    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;
}
```

## لینک‌های مفید

- [Nginx Documentation](https://nginx.org/en/docs/)
- [Nginx Beginner's Guide](https://nginx.org/en/docs/beginners_guide.html)
- [Nginx Configuration Guide](https://nginx.org/en/docs/http/ngx_http_core_module.html)
- [Nginx Load Balancing](https://nginx.org/en/docs/http/load_balancing.html)
- [Nginx SSL/TLS](https://nginx.org/en/docs/http/configuring_https_servers.html)

---

<div align="center">

[↑ بازگشت به بالا](#routing-configuration) | [← بازگشت به Nginx](Nginx-Home) | [← صفحه اصلی](Nginx-Home)

</div>
