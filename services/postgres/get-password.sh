#!/bin/bash

# Retrieve PostgreSQL password from Docker secret
set -e

SECRET_NAME="postgres_password_secret"

echo "🔐 Retrieving PostgreSQL password..."

# Check if secret exists
if ! docker secret ls --format "{{.Name}}" | grep -q "$SECRET_NAME"; then
    echo "❌ Secret '$SECRET_NAME' not found!"
    echo "💡 Run './generate-secrets.sh' first to create the secret"
    exit 1
fi

# Get secret content by creating a temporary service
echo "📝 Password for PostgreSQL user 'postgres':"
echo "======================================"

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
echo "   psql: psql 'postgresql://postgres:[PASSWORD]@localhost:5432/postgres?sslmode=require'"
echo "   URL:  postgresql://postgres:[PASSWORD]@localhost:5432/postgres?sslmode=require"
echo ""
echo "🔒 SSL is required for all connections"