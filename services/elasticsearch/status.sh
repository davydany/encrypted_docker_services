#!/bin/bash

# Check Elasticsearch service status
set -e

STACK_NAME="elasticsearch-stack"
SERVICE_NAME="elasticsearch"

echo "📊 Elasticsearch Service Status"
echo "==============================="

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
            echo "Testing Elasticsearch connection..."
            
            # Test cluster health
            PASSWORD_SECRET=$(docker secret inspect elastic_password_secret --format "{{.ID}}" 2>/dev/null)
            if [[ -n "$PASSWORD_SECRET" ]]; then
                # Create temporary service to get password and test connection
                TEMP_SERVICE="temp-es-health-$(date +%s)"
                docker service create \
                    --name $TEMP_SERVICE \
                    --secret elastic_password_secret \
                    --restart-condition none \
                    --network ${STACK_NAME}_elasticsearch \
                    curlimages/curl:latest \
                    sh -c 'PASSWORD=$(cat /run/secrets/elastic_password_secret) && curl -k -u elastic:$PASSWORD https://elasticsearch:9200/_cluster/health' >/dev/null 2>&1
                
                sleep 5
                HEALTH_OUTPUT=$(docker service logs $TEMP_SERVICE 2>/dev/null | tail -1)
                docker service rm $TEMP_SERVICE >/dev/null 2>&1
                
                if echo "$HEALTH_OUTPUT" | grep -q '"status":"green\|"status":"yellow"'; then
                    echo "✅ Elasticsearch cluster is healthy"
                    echo "📊 Cluster status: $(echo "$HEALTH_OUTPUT" | grep -o '"status":"[^"]*"')"
                else
                    echo "❌ Elasticsearch health check failed or cluster not ready"
                fi
            fi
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
docker secret ls --filter name=elastic_password_secret --format "table {{.Name}}\t{{.CreatedAt}}\t{{.UpdatedAt}}"

# Certificate information
echo ""
echo "🔒 SSL Certificates:"
if [[ -f "certs/elasticsearch.crt" ]]; then
    CERT_EXPIRY=$(openssl x509 -in certs/elasticsearch.crt -noout -enddate | cut -d= -f2)
    echo "Certificate expires: $CERT_EXPIRY"
    
    echo "Certificate Subject:"
    openssl x509 -in certs/elasticsearch.crt -noout -subject | sed 's/subject=/  /'
    
    echo "Certificate SAN:"
    openssl x509 -in certs/elasticsearch.crt -noout -text | grep -A1 "Subject Alternative Name" | tail -1 | sed 's/^[[:space:]]*/  /'
else
    echo "❌ Certificate files not found"
fi

echo ""
echo "💡 Useful commands:"
echo "   Get password:       ./get-password.sh"
echo "   View logs:          docker service logs ${STACK_NAME}_${SERVICE_NAME}"
echo "   Scale service:      docker service scale ${STACK_NAME}_${SERVICE_NAME}=2"
echo "   Remove service:     docker stack rm $STACK_NAME"
echo "   Test connection:    curl -k -u elastic:[PASSWORD] https://localhost:9200"
echo "   Cluster health:     curl -k -u elastic:[PASSWORD] https://localhost:9200/_cluster/health"