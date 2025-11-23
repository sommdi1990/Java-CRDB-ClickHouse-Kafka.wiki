# Docker Compose

<div align="right">

[← بازگشت به Docker](Docker-Home) | [← صفحه اصلی](Docker-Home)

</div>

---

## هدف

Orchestration تمام services با Docker Compose.

## ساختار

### Services

- **Backend Services**: تمام Spring Boot services
- **Frontend**: React application
- **Databases**: CockroachDB, ClickHouse, Redis
- **Message Queue**: Kafka
- **Monitoring**: Grafana, Prometheus
- **Security**: Keycloak
- **Gateway**: Nginx

## Configuration

### docker-compose.yml

```yaml
version: '3.8'

services:
  cockroachdb:
    image: cockroachdb/cockroach:latest
    ports:
      - "26257:26257"
    environment:
      - COCKROACH_DATABASE=app_db
  
  clickhouse:
    image: clickhouse/clickhouse-server:latest
    ports:
      - "8123:8123"
      - "9000:9000"
  
  redis:
    image: redis:alpine
    ports:
      - "6379:6379"
  
  kafka:
    image: confluentinc/cp-kafka:latest
    ports:
      - "9092:9092"
    environment:
      KAFKA_ZOOKEEPER_CONNECT: zookeeper:2181
  
  keycloak:
    image: quay.io/keycloak/keycloak:latest
    ports:
      - "8080:8080"
    environment:
      KEYCLOAK_ADMIN: admin
      KEYCLOAK_ADMIN_PASSWORD: admin
  
  grafana:
    image: grafana/grafana:latest
    ports:
      - "3000:3000"
  
  prometheus:
    image: prom/prometheus:latest
    ports:
      - "9090:9090"
  
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
```

## Networking

### Network Configuration

```yaml
networks:
  app-network:
    driver: bridge
```

## Volumes

### Data Persistence

```yaml
volumes:
  cockroachdb-data:
  clickhouse-data:
  redis-data:
  kafka-data:
```

## Environment Variables

### .env File

```env
POSTGRES_PASSWORD=password
REDIS_PASSWORD=password
KEYCLOAK_ADMIN_PASSWORD=admin
```

## Commands

### Start Services

```bash
docker-compose up -d
```

### Stop Services

```bash
docker-compose down
```

### View Logs

```bash
docker-compose logs -f [service-name]
```

### Scale Services

```bash
docker-compose up -d --scale service-name=3
```

## لینک‌های مفید

- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Docker Compose File Reference](https://docs.docker.com/compose/compose-file/)
- [Docker Networking](https://docs.docker.com/network/)
- [Docker Volumes](https://docs.docker.com/storage/volumes/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)

---

<div align="center">

[↑ بازگشت به بالا](#docker-compose) | [← بازگشت به Docker](Docker-Home) | [← صفحه اصلی](Docker-Home)

</div>

