FROM docker.io/openjdk:17-jdk-slim

WORKDIR /app

# Copy Maven files for dependency resolution
COPY pom.xml .
COPY src ./src

# Install Maven
RUN apt-get update && apt-get install -y maven && apt-get clean

# Build the application
RUN mvn clean package -DskipTests

# Copy the built JAR
RUN cp target/otel-demo-app-1.0.0.jar app.jar

# Download OpenTelemetry Java agent (for auto-instrumentation)
ADD https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v1.32.0/opentelemetry-javaagent.jar /app/opentelemetry-javaagent.jar

# Expose the application port
EXPOSE 8080

# Run the application with OpenTelemetry auto-instrumentation
ENTRYPOINT ["java", \
    "-javaagent:/app/opentelemetry-javaagent.jar", \
    "-Dotel.service.name=java-demo-app", \
    "-Dotel.service.version=1.0.0", \
    "-Dotel.exporter.otlp.endpoint=http://otel-collector:4317", \
    "-Dotel.exporter.otlp.protocol=grpc", \
    "-Dotel.resource.attributes=service.name=java-demo-app,service.version=1.0.0,deployment.environment=monitoring", \
    "-jar", "app.jar"]
