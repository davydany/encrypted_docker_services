#!/bin/bash

# Generate secrets and certificates for Redis service
set -e

echo "🔐 Generating Redis secrets and certificates..."

# Create certs directory
mkdir -p certs

# Generate a strong random password for Redis
REDIS_PASSWORD=$(openssl rand -base64 32)

# Create Docker secret for Redis password
echo "$REDIS_PASSWORD" | docker secret create redis_password_secret - 2>/dev/null || {
    echo "⚠️  Secret 'redis_password_secret' already exists. Removing and recreating..."
    docker secret rm redis_password_secret 2>/dev/null || true
    sleep 2
    echo "$REDIS_PASSWORD" | docker secret create redis_password_secret -
}

# Generate SSL certificates
echo "🔒 Generating SSL certificates..."

# Create CA private key
openssl genrsa -out certs/ca.key 4096

# Create CA certificate
openssl req -new -x509 -days 365 -key certs/ca.key -out certs/ca.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=OrgUnit/CN=RedisCA"

# Create Redis private key
openssl genrsa -out certs/redis.key 2048

# Create certificate signing request
openssl req -new -key certs/redis.key -out certs/redis.csr \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=OrgUnit/CN=redis"

# Create certificate extensions file
cat > certs/redis.ext << EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = redis
DNS.2 = localhost
IP.1 = 127.0.0.1
EOF

# Sign certificate with CA
openssl x509 -req -days 365 -in certs/redis.csr \
    -CA certs/ca.crt -CAkey certs/ca.key -CAcreateserial \
    -out certs/redis.crt -extensions v3_req -extfile certs/redis.ext

# Set proper permissions
chmod 644 certs/*.crt
chmod 600 certs/*.key
chmod 644 certs/redis.ext

# Clean up
rm certs/redis.csr certs/ca.srl

echo "✅ Redis secrets and certificates generated successfully!"
echo "📝 Redis password has been stored as Docker secret 'redis_password_secret'"
echo "🔒 SSL certificates generated in ./certs/ directory"
echo "   - CA Certificate: certs/ca.crt"
echo "   - Redis Certificate: certs/redis.crt"
echo "   - Redis Private Key: certs/redis.key"
echo ""
echo "💡 To retrieve the password later, run: ./get-password.sh"