# Java Demo Application with OpenTelemetry

This directory contains a Spring Boot application with OpenTelemetry tracing integration.

## Features

- **Spring Boot 3.1.5** with REST endpoints
- **OpenTelemetry auto-instrumentation** for distributed tracing
- **Custom manual spans** for detailed observability
- **Multiple endpoints** for testing different scenarios
- **Error simulation** for testing error handling and traces
- **Health checks** and actuator endpoints

## Application Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/hello?name=YourName` | Simple greeting endpoint |
| GET | `/api/users/{id}` | Get user details by ID |
| POST | `/api/orders` | Create a new order |
| GET | `/api/health` | Application health status |
| GET | `/api/simulate-error` | Simulate random errors for testing |
| GET | `/actuator/health` | Spring Boot actuator health |

## Tracing Features

The application implements comprehensive OpenTelemetry tracing:

1. **Auto-instrumentation**: HTTP requests, Spring components
2. **Manual spans**: Business logic operations
3. **Span attributes**: Custom metadata for better observability
4. **Error tracking**: Exception recording in spans
5. **Service topology**: Multi-layered service calls

## Testing the Application

After deployment, you can test with these curl commands:

```bash
# Simple hello endpoint
curl http://localhost:30080/api/hello?name=Alice

# Get user details
curl http://localhost:30080/api/users/123

# Create an order
curl -X POST http://localhost:30080/api/orders \
  -H 'Content-Type: application/json' \
  -d '{"product":"laptop","quantity":1,"price":1200}'

# Health check
curl http://localhost:30080/api/health

# Simulate error (for testing error traces)
curl http://localhost:30080/api/simulate-error
```

## Viewing Traces

1. Open Jaeger UI: http://localhost:16686
2. Select service: `java-demo-app`
3. Click "Find Traces" to see all traces
4. Click on individual traces to see detailed span information

## Architecture

```
HTTP Request → Java App → Business Service → Database Simulation
                    ↓
            OpenTelemetry Agent
                    ↓
            OTel Collector (gRPC)
                    ↓
               Jaeger (Traces)
```

The application sends traces via gRPC to the OpenTelemetry Collector, which forwards them to Jaeger for storage and visualization.
