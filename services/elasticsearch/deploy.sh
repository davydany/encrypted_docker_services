#!/bin/bash

# Deploy Elasticsearch service to Docker Swarm
set -e

SERVICE_NAME="elasticsearch"
STACK_NAME="elasticsearch-stack"

echo "🚀 Deploying Elasticsearch service..."

# Check if Docker Swarm is initialized
if ! docker node ls >/dev/null 2>&1; then
    echo "❌ Docker Swarm is not initialized!"
    echo "💡 Initialize swarm with: docker swarm init"
    exit 1
fi

# Check if secrets exist
if ! docker secret ls --format "{{.Name}}" | grep -q "elastic_password_secret"; then
    echo "❌ Elasticsearch password secret not found!"
    echo "💡 Run './generate-secrets.sh' first to create the required secrets"
    exit 1
fi

# Check for SSL certificates
if [[ ! -f "certs/elasticsearch.crt" ]] || [[ ! -f "certs/elasticsearch.key" ]] || [[ ! -f "certs/ca.crt" ]]; then
    echo "❌ SSL certificates not found!"
    echo "💡 Run './generate-secrets.sh' first to generate SSL certificates"
    exit 1
fi

# Set network name from environment variable or use default
NETWORK_NAME=${DOCKER_NETWORK:-elasticsearch_encrypted}
export DOCKER_NETWORK=$NETWORK_NAME

echo "🌐 Using network: $NETWORK_NAME"

# Create network if it doesn't exist and we're using the default
if [[ "$NETWORK_NAME" == "elasticsearch_encrypted" ]]; then
    if ! docker network ls --format "{{.Name}}" | grep -q "$NETWORK_NAME"; then
        echo "🌐 Creating encrypted overlay network: $NETWORK_NAME"
        docker network create \
            --driver overlay \
            --opt encrypted=true \
            $NETWORK_NAME
    fi
fi

# Deploy the stack
echo "📦 Deploying stack: $STACK_NAME"
docker stack deploy -c docker-stack.yml $STACK_NAME

# Wait for service to be ready
echo "⏳ Waiting for service to start..."
sleep 15

# Check service status
echo "📊 Service status:"
docker service ps ${STACK_NAME}_${SERVICE_NAME} --no-trunc

echo ""
echo "✅ Elasticsearch service deployed successfully!"
echo "🌐 Network: $NETWORK_NAME"
echo "🔌 HTTP API: https://localhost:9200"
echo "🔌 Transport: localhost:9300"
echo "👤 Username: elastic"
echo "🔐 Password: Run './get-password.sh' to retrieve"
echo "🔒 SSL/TLS: Enabled (X-Pack Security)"
echo ""
echo "💡 Check status with: ./status.sh"
echo "💡 Get password with: ./get-password.sh"
echo ""
echo "🔍 Test connection:"
echo "   curl -k -u elastic:[PASSWORD] https://localhost:9200"