# پروژه Infrastructure

## هدف

پروژه زیرساخت که امنیت و مدیریت کاربران و زیرساخت پروژه را بر عهده دارد.

## مسئولیت‌ها

### 1. امنیت

- Integration با Keycloak
- مدیریت JWT tokens
- Security policies
- Rate limiting

### 2. مدیریت کاربران

- Synchronization با Keycloak
- User profile management
- User preferences

### 3. زیرساخت مشترک

- Logging configuration
- Configuration management
- Health checks
- Metrics collection

## تکنولوژی‌ها

- Spring Boot 3.2.x
- Spring Security
- Spring Cloud Config
- Micrometer (برای metrics)

## API Endpoints

### Security

- `POST /api/auth/login`
- `POST /api/auth/logout`
- `POST /api/auth/refresh`

### User Management

- `GET /api/users/{id}`
- `PUT /api/users/{id}`
- `GET /api/users/me`

