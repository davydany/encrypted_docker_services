#!/bin/bash

# Generate secrets for PostgreSQL service
set -e

echo "🔐 Generating PostgreSQL secrets..."

# Generate a strong random password
POSTGRES_PASSWORD=$(openssl rand -base64 32)

# Create Docker secret for PostgreSQL password
echo "$POSTGRES_PASSWORD" | docker secret create postgres_password_secret - 2>/dev/null || {
    echo "⚠️  Secret 'postgres_password_secret' already exists. Removing and recreating..."
    docker secret rm postgres_password_secret 2>/dev/null || true
    sleep 2
    echo "$POSTGRES_PASSWORD" | docker secret create postgres_password_secret -
}

# Generate SSL certificates
echo "🔒 Generating SSL certificates..."

# Create private key
openssl genrsa -out server.key 2048
chmod 600 server.key

# Create certificate signing request
openssl req -new -key server.key -out server.csr -subj "/C=US/ST=State/L=City/O=Organization/OU=OrgUnit/CN=postgres"

# Create self-signed certificate
openssl x509 -req -days 365 -in server.csr -signkey server.key -out server.crt
chmod 644 server.crt

# Clean up CSR file
rm server.csr

echo "✅ PostgreSQL secrets generated successfully!"
echo "📝 Password has been stored as Docker secret 'postgres_password_secret'"
echo "🔒 SSL certificate and key generated"
echo ""
echo "💡 To retrieve the password later, run: ./get-password.sh"