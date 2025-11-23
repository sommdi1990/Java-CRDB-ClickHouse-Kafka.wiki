# Multi-stage Builds

## هدف

کاهش اندازه Docker images و افزایش امنیت با multi-stage builds.

## ساختار

### Stage 1: Build

- Maven build
- Compile code
- Run tests
- Package application

### Stage 2: Runtime

- Copy only necessary files
- Use minimal base image
- No build tools

## مثال

### Dockerfile

```dockerfile
# Stage 1: Build
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline
COPY src ./src
RUN mvn clean package -DskipTests

# Stage 2: Runtime
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
RUN addgroup -S spring && adduser -S spring -G spring
USER spring:spring
COPY --from=build /app/target/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
```

## مزایا

1. **Smaller Images**: کاهش اندازه image
2. **Security**: عدم وجود build tools در production
3. **Faster Deployment**: imageهای کوچک‌تر
4. **Better Caching**: بهبود layer caching

## Best Practices

1. **Use .dockerignore**: حذف فایل‌های غیرضروری
2. **Layer Ordering**: بهینه‌سازی ترتیب layers
3. **Minimal Base Images**: استفاده از alpine images
4. **Non-root User**: اجرا با user غیر root

