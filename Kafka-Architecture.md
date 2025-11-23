# معماری Kafka

<div align="right">

[← بازگشت به Kafka](Kafka-Home) | [← صفحه اصلی](Kafka-Home)

</div>

---

## هدف

معماری Kafka برای event-driven communication.

## Components

### 1. Kafka Cluster

- Brokers
- Topics
- Partitions
- Replication

### 2. Producers

- Event producers
- Schema registry
- Serialization

### 3. Consumers

- Event consumers
- Consumer groups
- Offset management

## Topics & Partitions

### Topic Structure

```
topic-name
├── partition-0
├── partition-1
└── partition-2
```

### Partitioning Strategy

- **Key-based**: Partition بر اساس key
- **Round-robin**: توزیع یکنواخت
- **Custom**: Partitioning سفارشی

## Event Schema

### Schema Registry

- **Avro**: Binary format
- **JSON Schema**: JSON format
- **Protobuf**: Google's format

### Schema Evolution

- Backward compatibility
- Forward compatibility
- Schema versioning

## Consumer Groups

### Group Coordination

- Load balancing
- Partition assignment
- Rebalancing

### Offset Management

- Automatic commits
- Manual commits
- Offset reset

## Best Practices

1. **Topic Naming**: نام‌گذاری استاندارد
2. **Partition Count**: تعداد مناسب partitions
3. **Replication Factor**: حداقل 3 replicas
4. **Retention Policy**: تنظیم retention

## لینک‌های مفید

- [Apache Kafka Documentation](https://kafka.apache.org/documentation/)
- [Kafka Getting Started](https://kafka.apache.org/documentation/#gettingStarted)
- [Kafka Streams Documentation](https://kafka.apache.org/documentation/streams/)
- [Confluent Platform Documentation](https://docs.confluent.io/platform/current/)
- [Schema Registry Documentation](https://docs.confluent.io/platform/current/schema-registry/index.html)
- [Kafka Best Practices](https://kafka.apache.org/documentation/#bestPractices)
- [Kafka Performance Tuning](https://kafka.apache.org/documentation/#performance)

---

<div align="center">

[↑ بازگشت به بالا](#معماری-kafka) | [← بازگشت به Kafka](Kafka-Home) | [← صفحه اصلی](Kafka-Home)

</div>

