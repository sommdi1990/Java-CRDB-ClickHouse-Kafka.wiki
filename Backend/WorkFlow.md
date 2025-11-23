# پروژه WorkFlow

## هدف

سیستم مدیریت روندهای کاری (Workflow) و نقش‌های تجاری (Business Role Management System).

## قابلیت‌ها

### 1. Workflow Engine

- پشتیبانی از BPMN 2.0
- تعریف و اجرای workflowها
- مدیریت state workflowها
- History و audit trail

### 2. Business Role Management

- تعریف نقش‌های تجاری
- تخصیص نقش‌ها به کاربران
- مدیریت سلسله مراتب نقش‌ها
- Dynamic role assignment

### 3. Business Rules Engine

- تعریف قواعد تجاری
- اجرای قواعد در workflowها
- Versioning قواعد

## تکنولوژی‌ها

- Spring Boot 3.2.x
- Camunda BPM (پیشنهادی)
- Drools (برای Business Rules)
- Spring State Machine (جایگزین سبک‌تر)

## API Endpoints

### Workflow

- `POST /api/workflows` - ایجاد workflow جدید
- `GET /api/workflows/{id}` - دریافت workflow
- `POST /api/workflows/{id}/start` - شروع workflow
- `GET /api/workflows/{id}/tasks` - دریافت tasks

### Business Roles

- `GET /api/business-roles` - لیست نقش‌ها
- `POST /api/business-roles` - ایجاد نقش جدید
- `PUT /api/business-roles/{id}` - به‌روزرسانی نقش
- `POST /api/business-roles/{id}/assign` - تخصیص نقش به کاربر

