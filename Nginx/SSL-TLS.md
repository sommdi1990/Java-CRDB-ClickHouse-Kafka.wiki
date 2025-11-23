# SSL/TLS

## هدف

پیکربندی SSL/TLS در Nginx.

## Configuration

### Basic SSL

```nginx
server {
    listen 443 ssl;
    server_name example.com;
    
    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;
}
```

### SSL Optimization

```nginx
ssl_protocols TLSv1.2 TLSv1.3;
ssl_ciphers HIGH:!aNULL:!MD5;
ssl_prefer_server_ciphers on;
```

## Let's Encrypt

### Certbot

```bash
certbot --nginx -d example.com
```

### Auto-renewal

```bash
certbot renew --dry-run
```

## Best Practices

1. **TLS 1.2+**: استفاده از TLS 1.2 یا بالاتر
2. **Strong Ciphers**: استفاده از cipherهای قوی
3. **HSTS**: HTTP Strict Transport Security
4. **Certificate Renewal**: auto-renewal

