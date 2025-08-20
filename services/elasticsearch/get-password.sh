#!/bin/bash

# Retrieve Elasticsearch password from Docker secret
set -e

SECRET_NAME="elastic_password_secret"

echo "🔐 Retrieving Elasticsearch password..."

# Check if secret exists
if ! docker secret ls --format "{{.Name}}" | grep -q "$SECRET_NAME"; then
    echo "❌ Secret '$SECRET_NAME' not found!"
    echo "💡 Run './generate-secrets.sh' first to create the secret"
    exit 1
fi

# Get secret content by creating a temporary service
echo "📝 Password for Elasticsearch user 'elastic':"
echo "=========================================="

# Use a temporary alpine container to read the secret
TEMP_SERVICE="temp-secret-reader-$(date +%s)"
docker service create \
    --name $TEMP_SERVICE \
    --secret $SECRET_NAME \
    --restart-condition none \
    alpine:latest \
    cat /run/secrets/$SECRET_NAME >/dev/null 2>&1

# Wait for the service to complete
sleep 3

# Get the logs (which contain the secret)
docker service logs $TEMP_SERVICE 2>/dev/null | grep -v "^temp-secret-reader" | tail -1

# Clean up
docker service rm $TEMP_SERVICE >/dev/null 2>&1

echo ""
echo "💡 Connection examples:"
echo "   curl: curl -k -u elastic:[PASSWORD] https://localhost:9200"
echo "   Health: curl -k -u elastic:[PASSWORD] https://localhost:9200/_cluster/health"
echo ""
echo "🔒 HTTPS is required for all connections"
echo "📋 API Documentation: https://www.elastic.co/guide/en/elasticsearch/reference/current/rest-apis.html"