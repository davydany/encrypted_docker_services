#!/bin/bash

# Deploy Redis service to Docker Swarm
set -e

SERVICE_NAME="redis"
STACK_NAME="redis-stack"

echo "🚀 Deploying Redis service..."

# Check if Docker Swarm is initialized
if ! docker node ls >/dev/null 2>&1; then
    echo "❌ Docker Swarm is not initialized!"
    echo "💡 Initialize swarm with: docker swarm init"
    exit 1
fi

# Check if secrets exist
if ! docker secret ls --format "{{.Name}}" | grep -q "redis_password_secret"; then
    echo "❌ Redis password secret not found!"
    echo "💡 Run './generate-secrets.sh' first to create the required secrets"
    exit 1
fi

# Check for SSL certificates
if [[ ! -f "certs/redis.crt" ]] || [[ ! -f "certs/redis.key" ]] || [[ ! -f "certs/ca.crt" ]]; then
    echo "❌ SSL certificates not found!"
    echo "💡 Run './generate-secrets.sh' first to generate SSL certificates"
    exit 1
fi

# Set network name from environment variable or use default
NETWORK_NAME=${DOCKER_NETWORK:-redis_encrypted}
export DOCKER_NETWORK=$NETWORK_NAME

echo "🌐 Using network: $NETWORK_NAME"

# Create network if it doesn't exist and we're using the default
if [[ "$NETWORK_NAME" == "redis_encrypted" ]]; then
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
sleep 10

# Check service status
echo "📊 Service status:"
docker service ps ${STACK_NAME}_${SERVICE_NAME} --no-trunc

echo ""
echo "✅ Redis service deployed successfully!"
echo "🌐 Network: $NETWORK_NAME"
echo "🔌 TLS Port: localhost:6380"
echo "🔐 Password: Run './get-password.sh' to retrieve"
echo "🔒 TLS: Required (TLS 1.2/1.3 enabled)"
echo ""
echo "💡 Check status with: ./status.sh"
echo "💡 Get password with: ./get-password.sh"
echo ""
echo "🔍 Test connection:"
echo "   redis-cli --tls --cert certs/redis.crt --key certs/redis.key --cacert certs/ca.crt -p 6380 -a [PASSWORD] ping"