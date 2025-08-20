#!/bin/bash

# Generate secrets and certificates for Elasticsearch service
set -e

echo "🔐 Generating Elasticsearch secrets and certificates..."

# Create certs directory
mkdir -p certs

# Generate a strong random password for elastic user
ELASTIC_PASSWORD=$(openssl rand -base64 32)

# Create Docker secret for Elasticsearch password
echo "$ELASTIC_PASSWORD" | docker secret create elastic_password_secret - 2>/dev/null || {
    echo "⚠️  Secret 'elastic_password_secret' already exists. Removing and recreating..."
    docker secret rm elastic_password_secret 2>/dev/null || true
    sleep 2
    echo "$ELASTIC_PASSWORD" | docker secret create elastic_password_secret -
}

# Generate SSL certificates
echo "🔒 Generating SSL certificates..."

# Create CA private key
openssl genrsa -out certs/ca.key 4096

# Create CA certificate
openssl req -new -x509 -days 365 -key certs/ca.key -out certs/ca.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=OrgUnit/CN=ElasticCA"

# Create Elasticsearch private key
openssl genrsa -out certs/elasticsearch.key 2048

# Create certificate signing request
openssl req -new -key certs/elasticsearch.key -out certs/elasticsearch.csr \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=OrgUnit/CN=elasticsearch"

# Create certificate extensions file
cat > certs/elasticsearch.ext << EOF
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, nonRepudiation, keyEncipherment, dataEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = elasticsearch
DNS.2 = localhost
IP.1 = 127.0.0.1
EOF

# Sign certificate with CA
openssl x509 -req -days 365 -in certs/elasticsearch.csr \
    -CA certs/ca.crt -CAkey certs/ca.key -CAcreateserial \
    -out certs/elasticsearch.crt -extensions v3_req -extfile certs/elasticsearch.ext

# Set proper permissions
chmod 644 certs/*.crt
chmod 600 certs/*.key
chmod 644 certs/elasticsearch.ext

# Clean up
rm certs/elasticsearch.csr certs/ca.srl

echo "✅ Elasticsearch secrets and certificates generated successfully!"
echo "📝 Elastic user password has been stored as Docker secret 'elastic_password_secret'"
echo "🔒 SSL certificates generated in ./certs/ directory"
echo "   - CA Certificate: certs/ca.crt"
echo "   - Elasticsearch Certificate: certs/elasticsearch.crt"
echo "   - Elasticsearch Private Key: certs/elasticsearch.key"
echo ""
echo "💡 To retrieve the password later, run: ./get-password.sh"