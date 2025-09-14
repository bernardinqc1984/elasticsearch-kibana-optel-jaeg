package com.monitoring.demo.service;

import io.opentelemetry.api.trace.Span;
import io.opentelemetry.api.trace.Tracer;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.HashMap;
import java.util.Map;
import java.util.Random;

@Service
public class BusinessService {

    private static final Logger logger = LoggerFactory.getLogger(BusinessService.class);
    private final Random random = new Random();

    @Autowired
    private Tracer tracer;

    public Map<String, Object> getUserDetails(String userId) {
        Span span = tracer.spanBuilder("business-service.get-user-details")
                .startSpan();
        
        try {
            span.setAttribute("service.method", "getUserDetails");
            span.setAttribute("user.id", userId);
            
            logger.info("Fetching user details for ID: {}", userId);
            
            // Simulate database call
            simulateDbCall("SELECT * FROM users WHERE id = ?", userId);
            
            // Simulate some business logic processing time
            try {
                Thread.sleep(random.nextInt(200) + 50);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new RuntimeException("User processing interrupted", e);
            }
            
            Map<String, Object> user = new HashMap<>();
            user.put("id", userId);
            user.put("name", "User " + userId);
            user.put("email", "user" + userId + "@example.com");
            user.put("role", random.nextBoolean() ? "admin" : "user");
            user.put("lastLogin", System.currentTimeMillis() - random.nextInt(86400000)); // Last 24h
            
            span.setAttribute("user.role", (String) user.get("role"));
            logger.info("User details retrieved successfully for ID: {}", userId);
            
            return user;
            
        } catch (Exception e) {
            span.recordException(e);
            logger.error("Error fetching user details for ID: {}", userId, e);
            throw new RuntimeException("Failed to fetch user details", e);
        } finally {
            span.end();
        }
    }

    public Map<String, Object> processOrder(Map<String, Object> orderData) {
        Span span = tracer.spanBuilder("business-service.process-order")
                .startSpan();
        
        try {
            span.setAttribute("service.method", "processOrder");
            
            logger.info("Processing order with data: {}", orderData);
            
            // Simulate validation
            validateOrder(orderData);
            
            // Simulate payment processing
            processPayment(orderData);
            
            // Simulate inventory check
            checkInventory(orderData);
            
            // Simulate order creation
            simulateDbCall("INSERT INTO orders", "order_data");
            
            Map<String, Object> result = new HashMap<>();
            result.put("status", "SUCCESS");
            result.put("message", "Order processed successfully");
            result.put("processingTime", random.nextInt(1000) + 500);
            
            logger.info("Order processed successfully");
            return result;
            
        } catch (Exception e) {
            span.recordException(e);
            logger.error("Error processing order", e);
            throw new RuntimeException("Failed to process order", e);
        } finally {
            span.end();
        }
    }

    private void validateOrder(Map<String, Object> orderData) {
        Span span = tracer.spanBuilder("business-service.validate-order")
                .startSpan();
        
        try {
            span.setAttribute("service.operation", "validation");
            logger.debug("Validating order data");
            
            // Simulate validation time
            try {
                Thread.sleep(random.nextInt(50) + 10);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new RuntimeException("Order validation interrupted", e);
            }
            
            // Randomly fail validation
            if (random.nextInt(10) == 0) {
                throw new IllegalArgumentException("Order validation failed");
            }
            
            span.setAttribute("validation.result", "success");
            
        } catch (Exception e) {
            span.recordException(e);
            span.setAttribute("validation.result", "failed");
            throw e;
        } finally {
            span.end();
        }
    }

    private void processPayment(Map<String, Object> orderData) {
        Span span = tracer.spanBuilder("business-service.process-payment")
                .startSpan();
        
        try {
            span.setAttribute("service.operation", "payment");
            logger.debug("Processing payment");
            
            // Simulate payment processing time
            try {
                Thread.sleep(random.nextInt(300) + 100);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new RuntimeException("Payment processing interrupted", e);
            }
            
            // Randomly fail payment
            if (random.nextInt(20) == 0) {
                throw new RuntimeException("Payment processing failed");
            }
            
            span.setAttribute("payment.result", "success");
            
        } catch (Exception e) {
            span.recordException(e);
            span.setAttribute("payment.result", "failed");
            throw e;
        } finally {
            span.end();
        }
    }

    private void checkInventory(Map<String, Object> orderData) {
        Span span = tracer.spanBuilder("business-service.check-inventory")
                .startSpan();
        
        try {
            span.setAttribute("service.operation", "inventory");
            logger.debug("Checking inventory");
            
            // Simulate external service call
            simulateDbCall("SELECT stock FROM inventory WHERE product_id = ?", "product_123");
            
            // Simulate inventory check time
            try {
                Thread.sleep(random.nextInt(100) + 25);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new RuntimeException("Inventory check interrupted", e);
            }
            
            span.setAttribute("inventory.available", true);
            
        } catch (Exception e) {
            span.recordException(e);
            throw e;
        } finally {
            span.end();
        }
    }

    private void simulateDbCall(String query, String param) {
        Span span = tracer.spanBuilder("database.query")
                .startSpan();
        
        try {
            span.setAttribute("db.statement", query);
            span.setAttribute("db.system", "postgresql");
            span.setAttribute("db.name", "demo_db");
            
            if (param != null) {
                span.setAttribute("db.parameter", param);
            }
            
            logger.debug("Executing database query: {}", query);
            
            // Simulate database response time
            try {
                Thread.sleep(random.nextInt(50) + 10);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new RuntimeException("Database operation interrupted", e);
            }
            
            span.setAttribute("db.rows_affected", random.nextInt(5) + 1);
            
        } catch (Exception e) {
            span.recordException(e);
            throw new RuntimeException("Database error", e);
        } finally {
            span.end();
        }
    }
}
