# پروژه Report Manager

## هدف

مدیریت تمام گزارش‌ها شامل نامه‌ها، گزارش‌های هوش تجاری و مدیریتی، و گزارش‌های چاپی.

## استراتژی گزارش‌دهی

### 1. JasperServer

- مدیریت و اجرای گزارش‌های استاندارد
- گزارش‌های از پیش تعریف شده
- Template management
- Report scheduling

### 2. DynamicReports

- تولید گزارش‌های کاملاً پویا
- گزارش‌های موقعیت‌محور
- ترکیب با Jasper reports (jrxml)

### 3. انواع گزارش‌ها

- **نامه‌ها**: گزارش‌های متنی و رسمی
- **گزارش‌های BI**: گزارش‌های تحلیلی و dashboardها
- **گزارش‌های مدیریتی**: گزارش‌های executive
- **گزارش‌های چاپی**: گزارش‌های فرمت‌بندی شده برای چاپ
- **گزارشات حسابداری**:
    - ترازنامه
    - سود و زیان
    - گردش حساب
    - دفتر کل
    - دفتر معین
    - دفتر روزنامه
    - تراز آزمایشی
    - گزارشات مالی دیگر

## تکنولوژی‌ها

- Spring Boot 3.2.x
- JasperReports Server
- DynamicReports
- Apache POI (برای Excel reports)
- iText (برای PDF reports)

## API Endpoints

### Reports

- `GET /api/reports` - لیست گزارش‌ها
- `POST /api/reports` - ایجاد گزارش جدید
- `GET /api/reports/{id}/generate` - تولید گزارش
- `POST /api/reports/{id}/schedule` - زمان‌بندی گزارش

### Templates

- `GET /api/templates` - لیست templateها
- `POST /api/templates` - آپلود template جدید
- `GET /api/templates/{id}` - دریافت template

