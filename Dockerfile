# Stage 1: Build and extract layered Spring Boot JAR
FROM maven:3.9.7-eclipse-temurin-17-alpine AS builder
WORKDIR /build

# Cache dependencies first
COPY pom.xml .
RUN mvn -B dependency:go-offline

# Build application JAR and extract Spring Boot layers
COPY src ./src
RUN mvn -B package -DskipTests \
    && java -Djarmode=layertools -jar target/bankapp-*.jar extract --destination /build/extracted

# Stage 2: Minimal non-root JRE runtime
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

# Create non-root user matching Kubernetes securityContext (UID/GID 1000)
RUN addgroup -g 1000 -S appgroup \
    && adduser -u 1000 -S appuser -G appgroup

# Copy layered JAR contents from builder stage for optimal layer caching
COPY --from=builder --chown=appuser:appgroup /build/extracted/dependencies/ ./
COPY --from=builder --chown=appuser:appgroup /build/extracted/spring-boot-loader/ ./
COPY --from=builder --chown=appuser:appgroup /build/extracted/snapshot-dependencies/ ./
COPY --from=builder --chown=appuser:appgroup /build/extracted/application/ ./

USER 1000:1000

EXPOSE 8080

ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0 -XX:+UseG1GC -XX:+ExitOnOutOfMemoryError -Djava.security.egd=file:/dev/./urandom"

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD wget -qO- http://localhost:8080/actuator/health/liveness || exit 1

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS org.springframework.boot.loader.launch.JarLauncher"]
