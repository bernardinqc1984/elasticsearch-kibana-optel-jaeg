#!/bin/bash

echo "Building Java Demo Application with OpenTelemetry using Podman..."

# Build the container image with Podman
echo "Building container image with Podman..."
cd java-app
podman build -t java-demo-app:latest .
cd ..

if [ $? -eq 0 ]; then
    echo " Container image built successfully with Podman"
else
    echo " Failed to build container image"
    exit 1
fi

# Check if we need to load the image into the cluster
echo "Checking Kubernetes cluster type..."
KUBE_CONTEXT=$(kubectl config current-context)

if [[ "$KUBE_CONTEXT" == *"minikube"* ]]; then
    echo "Detected minikube - loading image into minikube..."
    podman save java-demo-app:latest | minikube image load -
elif [[ "$KUBE_CONTEXT" == *"kind"* ]]; then
    echo "Detected kind - loading image into kind cluster..."
    podman save java-demo-app:latest | kind load image-archive /dev/stdin
else
    echo "Using local cluster - image should be available"
fi

# Deploy to Kubernetes
echo "Deploying to Kubernetes..."
kubectl apply -f manifests/java-app/java-app.yaml

if [ $? -eq 0 ]; then
    echo " Java demo app deployed successfully"
else
    echo " Failed to deploy Java demo app"
    exit 1
fi

# Wait for pod to be ready
echo "Waiting for pod to be ready..."
kubectl wait --for=condition=ready pod -l app=java-demo-app -n monitoring --timeout=300s

if [ $? -eq 0 ]; then
    echo " Java demo app is ready"
    echo ""
    echo " Java Demo Application Information:"
    echo "   Service URL (internal): http://java-demo-app:8080"
    echo "   NodePort URL (external): http://localhost:30080"
    echo ""
    echo " Available endpoints:"
    echo "   GET  /api/hello?name=YourName"
    echo "   GET  /api/users/{id}"
    echo "   POST /api/orders"
    echo "   GET  /api/health"
    echo "   GET  /api/simulate-error"
    echo "   GET  /actuator/health"
    echo ""
    echo " To test the application:"
    echo "   curl http://localhost:30080/api/hello?name=Test"
    echo "   curl http://localhost:30080/api/users/123"
    echo "   curl -X POST http://localhost:30080/api/orders -H 'Content-Type: application/json' -d '{\"product\":\"widget\",\"quantity\":2}'"
    echo ""
    echo " Check traces in Jaeger UI at: http://localhost:16686"
    echo "    Look for service: java-demo-app"
    echo ""
else
    echo " Pod did not become ready in time"
    echo "Check pod status:"
    kubectl get pods -l app=java-demo-app -n monitoring
    echo "Check pod logs:"
    kubectl logs -l app=java-demo-app -n monitoring
    exit 1
fi
