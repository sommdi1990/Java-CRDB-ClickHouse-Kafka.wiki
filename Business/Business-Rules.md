# قواعد تجاری

## هدف

قواعد تجاری و business logic در سیستم.

## Rule Types

### 1. Validation Rules

- Data validation
- Business validation
- Constraint checking

### 2. Calculation Rules

- Price calculation
- Tax calculation
- Discount calculation

### 3. Workflow Rules

- Approval rules
- Routing rules
- Notification rules

## Business Rules Engine

### Drools

- Rule definition
- Rule execution
- Rule management

### Example Rule

```java
rule "High Value Order"
when
    Order(total > 10000)
then
    order.setRequiresApproval(true);
end
```

## Rule Management

### Rule Repository

- Store rules
- Version control
- Rule testing

### Rule Execution

- Runtime execution
- Performance optimization
- Caching

## Integration

- **WorkFlow Service**: برای workflow rules
- **Business Services**: برای domain rules
- **Report Manager**: برای reporting rules

