# Schedule & Event Manager Service

<div align="right">

[← بازگشت به Backend](Backend-Home) | [← صفحه اصلی](Backend-Home)

</div>

---

## هدف

مدیریت Scheduleها و Eventها با استفاده از تقویم برای اجرای خودکار تسک‌ها.

## قابلیت‌ها

### 1. Job Scheduling

- Scheduled jobs
- Cron expressions
- Recurring tasks
- One-time tasks

### 2. Calendar Management

- تقویم شمسی و میلادی
- تعطیلات
- رویدادهای خاص
- Business days

### 3. Event Management

- ایجاد events
- مدیریت events
- Notifications
- Reminders

### 4. Task Execution

- اجرای خودکار tasks
- Retry mechanism
- Error handling
- Job history

## تکنولوژی‌ها

- **Quartz Scheduler**: برای job scheduling
- **Spring Scheduler**: برای simple scheduling
- **Calendar Libraries**: برای مدیریت تقویم

## Job Scheduling

### Quartz Configuration

```java
@Configuration
public class QuartzConfig {
    @Bean
    public JobDetail documentArchiveJob() {
        return JobBuilder.newJob(DocumentArchiveJob.class)
            .withIdentity("documentArchiveJob")
            .storeDurably()
            .build();
    }
    
    @Bean
    public Trigger documentArchiveTrigger() {
        return TriggerBuilder.newTrigger()
            .forJob(documentArchiveJob())
            .withIdentity("documentArchiveTrigger")
            .withSchedule(CronScheduleBuilder.cronSchedule("0 0 2 * * ?")) // Daily at 2 AM
            .build();
    }
}
```

### Spring Scheduler

```java
@Component
public class ScheduledTasks {
    @Scheduled(cron = "0 0 0 * * ?") // Daily at midnight
    public void dailyReport() {
        // Generate daily report
    }
    
    @Scheduled(fixedDelay = 900000) // Every 15 minutes
    public void processBuffer() {
        // Process Redis buffer to ClickHouse
    }
}
```

## Calendar Management

### Persian Calendar

```java
@Service
public class CalendarService {
    public boolean isBusinessDay(LocalDate date) {
        // Check if date is business day
        // Consider weekends and holidays
    }
    
    public LocalDate getNextBusinessDay(LocalDate date) {
        // Get next business day
    }
}
```

## Event Management

### Event Entity

```java
@Entity
public class Event {
    @Id
    private UUID id;
    private String title;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private String description;
    private EventType type;
    private List<Reminder> reminders;
}
```

### Reminders

- **Email Reminders**: ارسال ایمیل
- **SMS Reminders**: ارسال SMS
- **Push Notifications**: Push notifications
- **In-app Notifications**: In-app notifications

## API Endpoints

### Scheduling

- `POST /api/schedule/jobs` - ایجاد job جدید
- `GET /api/schedule/jobs` - لیست jobs
- `PUT /api/schedule/jobs/{id}` - به‌روزرسانی job
- `DELETE /api/schedule/jobs/{id}` - حذف job
- `POST /api/schedule/jobs/{id}/trigger` - Trigger job manually

### Events

- `POST /api/events` - ایجاد event جدید
- `GET /api/events` - لیست events
- `GET /api/events/{id}` - دریافت event
- `PUT /api/events/{id}` - به‌روزرسانی event
- `DELETE /api/events/{id}` - حذف event

### Calendar

- `GET /api/calendar/business-days` - لیست business days
- `GET /api/calendar/holidays` - لیست تعطیلات
- `GET /api/calendar/events` - Events در بازه زمانی

## Integration

- **Messaging Service**: برای notifications
- **WorkFlow Service**: برای workflow execution
- **Report Manager**: برای scheduled reports

## لینک‌های مفید

- [Quartz Scheduler Documentation](https://www.quartz-scheduler.org/documentation/)
- [Quartz Tutorial](https://www.quartz-scheduler.org/documentation/quartz-2.3.0/tutorials/)
- [Spring Scheduler Documentation](https://docs.spring.io/spring-framework/reference/integration/scheduling.html)
- [Cron Expression Guide](https://www.quartz-scheduler.org/documentation/quartz-2.3.0/tutorials/crontrigger.html)
- [Persian Calendar Libraries](https://github.com/ilius/starcal)
- [iCal Specification](https://icalendar.org/)
- [RFC 5545 - iCalendar](https://datatracker.ietf.org/doc/html/rfc5545)

---

<div align="center">

[↑ بازگشت به بالا](#schedule--event-manager-service) | [← بازگشت به Backend](Backend-Home) | [← صفحه اصلی](Backend-Home)

</div>

