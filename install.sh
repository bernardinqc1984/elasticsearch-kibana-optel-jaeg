#!/bin/bash

# Kubernetes Monitoring Stack Installer
# ElasticSearch + Fluentd + Jaeger + OpenTelemetry

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="monitoring"
ELASTICSEARCH_VERSION="8.5.1"
JAEGER_VERSION="1.52.0"

echo -e "${BLUE} Installing Kubernetes Monitoring Stack${NC}"
echo -e "${BLUE}======================================${NC}"

# Function to print status
print_status() {
    echo -e "${GREEN} $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}  $1${NC}"
}

print_error() {
    echo -e "${RED} $1${NC}"
}

# Check prerequisites
echo -e "\n${BLUE}Checking prerequisites...${NC}"

# Check kubectl
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl is not installed. Please install kubectl first."
    exit 1
fi
print_status "kubectl found"

# Check helm
if ! command -v helm &> /dev/null; then
    print_error "helm is not installed. Please install helm first."
    exit 1
fi
print_status "helm found"

# Check cluster connection
if ! kubectl cluster-info &> /dev/null; then
    print_error "Cannot connect to Kubernetes cluster. Please check your kubeconfig."
    exit 1
fi
print_status "Kubernetes cluster connection verified"

# Create namespace
echo -e "\n${BLUE}Creating namespace...${NC}"
kubectl apply -f manifests/namespace.yaml
print_status "Namespace '${NAMESPACE}' created"

# Add Helm repositories
echo -e "\n${BLUE}Adding Helm repositories...${NC}"
helm repo add elastic https://helm.elastic.co
helm repo add jaegertracing https://jaegertracing.github.io/helm-charts
helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts
helm repo update
print_status "Helm repositories added and updated"

# Install ElasticSearch
echo -e "\n${BLUE}Installing ElasticSearch...${NC}"
kubectl apply -f manifests/elasticsearch/
print_status "ElasticSearch deployment created"

# Wait for ElasticSearch to be ready
echo -e "${YELLOW}Waiting for ElasticSearch to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=elasticsearch -n ${NAMESPACE} --timeout=300s
print_status "ElasticSearch is ready"

# Create ElasticSearch index templates
echo -e "\n${BLUE}Creating ElasticSearch index templates...${NC}"
sleep 30  # Give ES time to fully start
kubectl port-forward svc/elasticsearch 9200:9200 -n ${NAMESPACE} &
PORT_FORWARD_PID=$!
sleep 10

# Wait for Elasticsearch to be ready
echo -e "${YELLOW}Waiting for Elasticsearch to be ready...${NC}"
until curl -s "localhost:9200/_cluster/health" > /dev/null; do
    echo -e "${YELLOW}Waiting for Elasticsearch...${NC}"
    sleep 5
done
print_status "Elasticsearch is ready"

# Create Fluentd index template
echo -e "${YELLOW}Creating Fluentd index template...${NC}"
curl -X PUT "localhost:9200/_index_template/fluentd-logs" \
  -H 'Content-Type: application/json' \
  -d @configs/elasticsearch-index.json || true
print_status "Fluentd index template created"

# Create Jaeger index template
echo -e "${YELLOW}Creating Jaeger index template for ES 7.x compatibility...${NC}"
curl -X DELETE "localhost:9200/_index_template/jaeger-spans" 2>/dev/null || true
curl -X PUT "localhost:9200/_index_template/jaeger-spans" \
  -H 'Content-Type: application/json' \
  -d @configs/jaeger-elasticsearch-index.json || true
print_status "Jaeger index template created for ES 7.x"

# Create OpenTelemetry logs index template
echo -e "${YELLOW}Creating OpenTelemetry logs index template...${NC}"
curl -X PUT "localhost:9200/_index_template/otel-logs" \
  -H 'Content-Type: application/json' \
  -d @configs/otel-logs-elasticsearch-index.json || true
print_status "OpenTelemetry logs index template created"

# Create initial indices
echo -e "${YELLOW}Creating initial indices...${NC}"
curl -X PUT "localhost:9200/jaeger-span-$(date +%Y-%m-%d)" -H "Content-Type: application/json" -d '{}' || true
curl -X PUT "localhost:9200/jaeger-service-$(date +%Y-%m-%d)" -H "Content-Type: application/json" -d '{}' || true
curl -X PUT "localhost:9200/otel-logs-$(date +%Y.%m.%d)" -H "Content-Type: application/json" -d '{}' || true
print_status "Initial indices created"

kill $PORT_FORWARD_PID 2>/dev/null || true
print_status "ElasticSearch index templates and indices created"

# Install Fluentd
echo -e "\n${BLUE}Installing Fluentd...${NC}"
kubectl apply -f manifests/fluentd/
print_status "Fluentd DaemonSet created"

# Wait for Fluentd to be ready with more flexible approach
echo -e "${YELLOW}Waiting for Fluentd to be ready...${NC}"
sleep 30  # Give Fluentd time to start
if kubectl wait --for=condition=ready pod -l app=fluentd -n ${NAMESPACE} --timeout=120s 2>/dev/null; then
    print_status "Fluentd is ready"
else
    print_warning "Fluentd may still be starting, continuing with installation..."
    # Check if pods are at least running
    RUNNING_PODS=$(kubectl get pods -n ${NAMESPACE} -l app=fluentd --no-headers | grep -c "Running" || echo "0")
    if [ "$RUNNING_PODS" -gt 0 ]; then
        print_status "Fluentd pods are running ($RUNNING_PODS pods)"
    else
        print_warning "Fluentd pods may still be starting"
    fi
fi

# Install Kibana
echo -e "\n${BLUE}Installing Kibana...${NC}"
kubectl apply -f manifests/kibana/
print_status "Kibana deployment created"

# Wait for Kibana to be ready
echo -e "${YELLOW}Waiting for Kibana to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=kibana -n ${NAMESPACE} --timeout=300s
print_status "Kibana is ready"

# Install Jaeger
echo -e "\n${BLUE}Installing Jaeger...${NC}"
# Delete existing Jaeger deployment and replicasets to ensure clean installation
kubectl delete deployment jaeger -n ${NAMESPACE} --ignore-not-found=true
kubectl delete rs -l app=jaeger -n ${NAMESPACE} --ignore-not-found=true
echo -e "${YELLOW}Waiting for old Jaeger pods to terminate...${NC}"
kubectl wait --for=delete pod -l app=jaeger -n ${NAMESPACE} --timeout=120s || true
sleep 5

kubectl apply -f manifests/jaeger/
print_status "Jaeger deployment created"

# Wait for Jaeger to be ready
echo -e "${YELLOW}Waiting for Jaeger to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=jaeger -n ${NAMESPACE} --timeout=300s
print_status "Jaeger is ready"

# Install OpenTelemetry Collector
echo -e "\n${BLUE}Installing OpenTelemetry Collector...${NC}"
kubectl apply -f manifests/opentelemetry/
print_status "OpenTelemetry Collector deployment created"

# Wait for OpenTelemetry to be ready
echo -e "${YELLOW}Waiting for OpenTelemetry Collector to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=otel-collector -n ${NAMESPACE} --timeout=300s
print_status "OpenTelemetry Collector is ready"

# Deploy sample application
echo -e "\n${BLUE}Deploying sample application...${NC}"
kubectl apply -f manifests/sample-app/
print_status "Sample application deployed"

# Final status check
echo -e "\n${BLUE}Final status check...${NC}"
kubectl get pods -n ${NAMESPACE}

echo -e "\n${GREEN} Installation completed successfully!${NC}"
echo -e "\n${BLUE}Access your services:${NC}"
echo -e "${YELLOW}ElasticSearch:${NC} kubectl port-forward svc/elasticsearch 9200:9200 -n ${NAMESPACE}"
echo -e "${YELLOW}Kibana UI:${NC} kubectl port-forward svc/kibana 5601:5601 -n ${NAMESPACE}"
echo -e "${YELLOW}Jaeger UI:${NC} kubectl port-forward svc/jaeger-query 16686:16686 -n ${NAMESPACE}"
echo -e "${YELLOW}Sample App:${NC} kubectl port-forward svc/sample-app 8080:8080 -n ${NAMESPACE}"

echo -e "\n${BLUE}To check status anytime, run:${NC} ./check-status.sh"
echo -e "${BLUE}To uninstall everything, run:${NC} ./uninstall.sh"
