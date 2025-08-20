#!/bin/bash

# Check PostgreSQL service status
set -e

STACK_NAME="postgres-stack"
SERVICE_NAME="postgres"

echo "📊 PostgreSQL Service Status"
echo "=============================="

# Check if stack exists
if ! docker stack ls --format "{{.Name}}" | grep -q "$STACK_NAME"; then
    echo "❌ Stack '$STACK_NAME' is not deployed"
    echo "💡 Deploy with: ./deploy.sh"
    exit 1
fi

# Service status
echo "🔍 Service Information:"
docker service ls --filter name=${STACK_NAME}_${SERVICE_NAME} --format "table {{.Name}}\t{{.Mode}}\t{{.Replicas}}\t{{.Image}}\t{{.Ports}}"

echo ""
echo "📋 Service Tasks:"
docker service ps ${STACK_NAME}_${SERVICE_NAME} --format "table {{.Name}}\t{{.Node}}\t{{.DesiredState}}\t{{.CurrentState}}\t{{.Error}}" --no-trunc

# Health check
echo ""
echo "🏥 Health Status:"
SERVICE_ID=$(docker service ls --filter name=${STACK_NAME}_${SERVICE_NAME} --format "{{.ID}}")
if [[ -n "$SERVICE_ID" ]]; then
    TASK_ID=$(docker service ps $SERVICE_ID --format "{{.ID}}" --filter "desired-state=running" | head -n1)
    if [[ -n "$TASK_ID" ]]; then
        CONTAINER_ID=$(docker inspect $TASK_ID --format "{{.Status.ContainerStatus.ContainerID}}")
        if [[ -n "$CONTAINER_ID" ]]; then
            echo "Testing PostgreSQL connection..."
            docker exec $CONTAINER_ID pg_isready -U postgres -h localhost 2>/dev/null && {
                echo "✅ PostgreSQL is healthy and accepting connections"
            } || {
                echo "❌ PostgreSQL health check failed"
            }
        fi
    fi
fi

# Network information
echo ""
echo "🌐 Network Information:"
NETWORK_NAME=$(docker service inspect ${STACK_NAME}_${SERVICE_NAME} --format "{{range .Spec.TaskTemplate.Networks}}{{.Target}}{{end}}" 2>/dev/null || echo "unknown")
echo "Network: $NETWORK_NAME"

# Secret information
echo ""
echo "🔐 Secrets:"
docker secret ls --filter name=postgres_password_secret --format "table {{.Name}}\t{{.CreatedAt}}\t{{.UpdatedAt}}"

echo ""
echo "💡 Useful commands:"
echo "   Get password:     ./get-password.sh"
echo "   View logs:        docker service logs ${STACK_NAME}_${SERVICE_NAME}"
echo "   Scale service:    docker service scale ${STACK_NAME}_${SERVICE_NAME}=2"
echo "   Remove service:   docker stack rm $STACK_NAME"