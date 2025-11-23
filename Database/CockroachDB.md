# CockroachDB

## نقش

دیتابیس اصلی سیستم که همه ماژول‌ها به صورت یکپارچه از آن استفاده می‌کنند.

## ویژگی‌ها

- Distributed SQL database
- ACID compliance
- Horizontal scalability
- PostgreSQL compatibility
- Multi-region support

## ساختار

- هر ماژول schema مخصوص به خود را دارد
- Shared tables برای داده‌های مشترک
- Foreign keys برای integrity

## Connection Pooling

- استفاده از HikariCP
- Configuration در application.yml

## Backup & Recovery

- Automated backups
- Point-in-time recovery
- Replication strategy

## Monitoring

- CockroachDB Admin UI
- Integration با Prometheus
- Query performance monitoring

