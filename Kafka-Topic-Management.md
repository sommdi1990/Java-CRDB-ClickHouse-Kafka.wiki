# Topic Management

<div align="right">

[← بازگشت به Kafka](Kafka-Home) | [← صفحه اصلی](Kafka-Home)

</div>

---

## هدف

مدیریت Topics در Kafka.

## Topic Creation

### Command Line

```bash
kafka-topics --create \
  --topic order-events \
  --bootstrap-server localhost:9092 \
  --partitions 3 \
  --replication-factor 3
```

### Configuration

```yaml
kafka:
  topics:
    order-events:
      partitions: 3
      replication-factor: 3
      retention-ms: 604800000  # 7 days
```

## Topic Configuration

### Retention

- **Time-based**: retention بر اساس زمان
- **Size-based**: retention بر اساس حجم
- **Both**: ترکیب هر دو

### Compression

- **GZIP**: High compression
- **Snappy**: Fast compression
- **LZ4**: Balanced

## Topic Monitoring

### Metrics

- Message rate
- Lag
- Partition count
- Replication status

### Tools

- **Kafka Manager**: Web UI
- **Kafdrop**: Web UI
- **Confluent Control Center**: Enterprise UI

## Best Practices

1. **Naming Convention**: نام‌گذاری استاندارد
2. **Partition Count**: تعداد مناسب
3. **Replication**: حداقل 3 replicas
4. **Retention**: تنظیم مناسب retention

## لینک‌های مفید

- [Apache Kafka Documentation](https://kafka.apache.org/documentation/)
- [Kafka Topic Configuration](https://kafka.apache.org/documentation/#topicconfigs)
- [Kafka Manager](https://github.com/yahoo/kafka-manager)
- [Kafdrop Documentation](https://github.com/obsidiandynamics/kafdrop)
- [Confluent Control Center](https://docs.confluent.io/platform/current/control-center/index.html)
- [Kafka Best Practices](https://kafka.apache.org/documentation/#bestPractices)

---

<div align="center">

[↑ بازگشت به بالا](#topic-management) | [← بازگشت به Kafka](Kafka-Home) | [← صفحه اصلی](Kafka-Home)

</div>

