package com.monitoring.demo.controller;

import com.monitoring.demo.service.BusinessService;
import io.opentelemetry.api.trace.Span;
import io.opentelemetry.api.trace.Tracer;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;
import java.util.Random;

@RestController
@RequestMapping("/api")
public class DemoController {

    private static final Logger logger = LoggerFactory.getLogger(DemoController.class);
    private final Random random = new Random();

    @Autowired
    private Tracer tracer;

    @Autowired
    private BusinessService businessService;

    @GetMapping("/hello")
    public Map<String, Object> hello(@RequestParam(defaultValue = "World") String name) {
        Span span = tracer.spanBuilder("hello-endpoint")
                .startSpan();
        
        try {
            span.setAttribute("user.name", name);
            span.setAttribute("endpoint", "hello");
            
            logger.info("Processing hello request for: {}", name);
            
            // Simulate some work
            Thread.sleep(random.nextInt(100));
            
            Map<String, Object> response = new HashMap<>();
            response.put("message", "Hello, " + name + "!");
            response.put("timestamp", System.currentTimeMillis());
            response.put("service", "java-demo-app");
            
            span.setAttribute("response.size", response.size());
            return response;
            
        } catch (Exception e) {
            span.recordException(e);
            logger.error("Error in hello endpoint", e);
            throw new RuntimeException("Internal error", e);
        } finally {
            span.end();
        }
    }

    @GetMapping("/users/{id}")
    public Map<String, Object> getUser(@PathVariable String id) {
        Span span = tracer.spanBuilder("get-user")
                .startSpan();
        
        try {
            span.setAttribute("user.id", id);
            span.setAttribute("operation", "get-user");
            
            logger.info("Fetching user with ID: {}", id);
            
            Map<String, Object> user = businessService.getUserDetails(id);
            
            span.setAttribute("user.found", user != null);
            return user;
            
        } finally {
            span.end();
        }
    }

    @PostMapping("/orders")
    public Map<String, Object> createOrder(@RequestBody Map<String, Object> orderData) {
        Span span = tracer.spanBuilder("create-order")
                .startSpan();
        
        try {
            String orderId = "ORDER-" + System.currentTimeMillis();
            span.setAttribute("order.id", orderId);
            span.setAttribute("operation", "create-order");
            
            logger.info("Creating order: {}", orderId);
            
            Map<String, Object> result = businessService.processOrder(orderData);
            result.put("orderId", orderId);
            
            span.setAttribute("order.status", "created");
            return result;
            
        } finally {
            span.end();
        }
    }

    @GetMapping("/health")
    public Map<String, String> health() {
        Map<String, String> status = new HashMap<>();
        status.put("status", "UP");
        status.put("service", "java-demo-app");
        status.put("timestamp", String.valueOf(System.currentTimeMillis()));
        return status;
    }

    @GetMapping("/simulate-error")
    public Map<String, String> simulateError() {
        Span span = tracer.spanBuilder("simulate-error")
                .startSpan();
        
        try {
            span.setAttribute("operation", "simulate-error");
            logger.error("Simulating an error condition");
            
            // Randomly throw different types of errors
            int errorType = random.nextInt(3);
            switch (errorType) {
                case 0:
                    throw new IllegalArgumentException("Invalid argument provided");
                case 1:
                    throw new RuntimeException("Service temporarily unavailable");
                default:
                    throw new Exception("Unexpected error occurred");
            }
            
        } catch (Exception e) {
            span.recordException(e);
            span.setAttribute("error", true);
            logger.error("Error occurred in simulate-error endpoint", e);
            throw new RuntimeException("Simulated error", e);
        } finally {
            span.end();
        }
    }
}
