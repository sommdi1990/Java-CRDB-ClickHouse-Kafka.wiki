# Unit Testing

## هدف

تست‌های واحد برای classes و methods.

## Best Practices

### 1. AAA Pattern

- **Arrange**: Setup test data
- **Act**: Execute method
- **Assert**: Verify results

### 2. Test Isolation

- Independent tests
- No shared state
- Clean setup/teardown

### 3. Naming Convention

- Descriptive names
- Should/When/Then format
- Clear intent

## Example

```java
@Test
void shouldCalculateTotalPrice_WhenItemsAdded() {
    // Arrange
    Order order = new Order();
    Product product = new Product("Item", new Money(100));
    
    // Act
    order.addItem(product, new Quantity(2));
    
    // Assert
    assertThat(order.getTotal()).isEqualTo(new Money(200));
}
```

## Coverage

- **Line Coverage**: حداقل 80%
- **Branch Coverage**: حداقل 75%
- **Mutation Testing**: برای کیفیت

