# Load Balancing

## هدف

Load balancing با Nginx.

## Load Balancing Methods

### 1. Round Robin

```nginx
upstream backend {
    server backend1:8080;
    server backend2:8080;
    server backend3:8080;
}
```

### 2. Least Connections

```nginx
upstream backend {
    least_conn;
    server backend1:8080;
    server backend2:8080;
}
```

### 3. IP Hash

```nginx
upstream backend {
    ip_hash;
    server backend1:8080;
    server backend2:8080;
}
```

## Health Checks

### Active Health Checks

```nginx
upstream backend {
    server backend1:8080;
    server backend2:8080;
    
    health_check;
}
```

## Session Persistence

### Sticky Sessions

```nginx
upstream backend {
    ip_hash;
    server backend1:8080;
    server backend2:8080;
}
```

