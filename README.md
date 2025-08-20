# Encrypted Docker Services

I've created this collection of production-ready database services with encryption in transit built right in. No more worrying about configuring SSL/TLS - I've done all the heavy lifting so you can deploy secure database instances with just a few commands.

## What I've Built

I've designed three self-contained services that you can deploy to Docker Swarm with encryption enabled out of the box:

### 🐘 PostgreSQL with SSL/TLS
- **Location**: `services/postgres/`
- **What it provides**: PostgreSQL 16 with mandatory SSL connections
- **Encryption**: TLS 1.2/1.3 with strong cipher suites
- **Port**: 5432 (SSL required)

### 🔍 Elasticsearch with X-Pack Security  
- **Location**: `services/elasticsearch/`
- **What it provides**: Elasticsearch 8.11 with X-Pack Security
- **Encryption**: HTTPS-only with certificate-based security
- **Port**: 9200 (HTTPS), 9300 (transport)

### ⚡ Redis with TLS
- **Location**: `services/redis/`
- **What it provides**: Redis 7 with TLS encryption
- **Encryption**: TLS 1.2/1.3, plain text disabled
- **Port**: 6380 (TLS only)

## Why I Built This

I got tired of manually configuring SSL certificates and encryption settings every time I needed a secure database for development or production. I wanted something that would:

- Work out of the box with zero configuration
- Generate secure passwords automatically
- Handle certificate generation and management
- Support existing Docker networks
- Be completely self-contained per service
- Provide production-ready configurations

## Quick Start

Each service is completely independent. Here's how I designed them to work:

### For Any Service:
```bash
# Navigate to the service directory
cd services/[postgres|elasticsearch|redis]

# Generate secrets and certificates
./generate-secrets.sh

# Deploy to Docker Swarm
./deploy.sh

# Check if everything is running
./status.sh

# Get the generated password
./get-password.sh
```

### Using Custom Networks
I've made it easy to integrate with your existing infrastructure:

```bash
# Use your existing Docker network
export DOCKER_NETWORK=my_production_network
./deploy.sh
```

If you don't specify a network, I'll create an encrypted overlay network for each service automatically.

## What Each Service Includes

I've made sure every service is completely self-contained with everything you need:

- **Docker Swarm stack file** - Production-ready configuration
- **Certificate generation** - Self-signed certificates with proper SANs
- **Secret management** - Docker secrets for passwords (never stored in files)
- **Deploy script** - One-command deployment with network detection
- **Status monitoring** - Health checks and service information
- **Password retrieval** - Easy access to generated passwords
- **Complete documentation** - Everything you need to know

## Prerequisites

I've designed this to work with standard Docker environments:

- Docker Swarm initialized (`docker swarm init`)
- OpenSSL installed (for certificate generation)
- Sufficient system resources

### Initialize Docker Swarm
If you haven't already:
```bash
docker swarm init
```

## Architecture Decisions I Made

### Security First
- All services require encryption in transit
- Passwords generated with 32 bytes of entropy
- Self-signed certificates with proper Subject Alternative Names
- Docker secrets instead of environment variables
- Network encryption enabled by default

### Production Ready
- Resource limits and reservations
- Health checks with appropriate timeouts
- Restart policies for automatic recovery
- Persistent volumes for data
- Proper logging configuration

### Operational Simplicity
- Each service is completely independent
- No shared dependencies between services
- Clear error messages and troubleshooting guides
- Simple one-command deployment
- Easy password and certificate management

## Network Configuration

I've built flexibility into the network configuration:

### Default Behavior
Each service creates its own encrypted overlay network:
- `postgres_encrypted`
- `elasticsearch_encrypted` 
- `redis_encrypted`

### Custom Networks
You can integrate with existing networks by setting the `DOCKER_NETWORK` environment variable before deploying:

```bash
export DOCKER_NETWORK=backend_services
cd services/postgres
./deploy.sh  # Will use 'backend_services' network
```

This is particularly useful when you want multiple services to communicate or when integrating with existing infrastructure.

## Service Management

### Deploying Multiple Services
```bash
# Deploy all services to the same network
export DOCKER_NETWORK=database_tier

# PostgreSQL
cd services/postgres
./generate-secrets.sh && ./deploy.sh

# Elasticsearch  
cd ../elasticsearch
./generate-secrets.sh && ./deploy.sh

# Redis
cd ../redis
./generate-secrets.sh && ./deploy.sh
```

### Monitoring All Services
I've included status scripts for each service:
```bash
# Check all services
for service in postgres elasticsearch redis; do
    echo "=== $service ==="
    cd services/$service && ./status.sh
    cd ../..
done
```

### Cleanup
```bash
# Remove individual services
docker stack rm postgres-stack
docker stack rm elasticsearch-stack
docker stack rm redis-stack

# Remove networks (if using defaults)
docker network rm postgres_encrypted elasticsearch_encrypted redis_encrypted
```

## Connection Examples

I've included comprehensive connection examples in each service's README, but here are the basics:

### PostgreSQL
```bash
PASSWORD=$(cd services/postgres && ./get-password.sh | tail -1)
psql "postgresql://postgres:$PASSWORD@localhost:5432/postgres?sslmode=require"
```

### Elasticsearch
```bash
PASSWORD=$(cd services/elasticsearch && ./get-password.sh | tail -1)
curl -k -u elastic:$PASSWORD https://localhost:9200
```

### Redis
```bash
PASSWORD=$(cd services/redis && ./get-password.sh | tail -1)
redis-cli --tls --cert services/redis/certs/redis.crt \
  --key services/redis/certs/redis.key \
  --cacert services/redis/certs/ca.crt \
  -p 6380 -a $PASSWORD ping
```

## Troubleshooting

### Common Issues I've Solved

**Docker Swarm Not Initialized**
```bash
docker swarm init
```

**Service Won't Start**
- Check the service logs: `docker service logs [stack-name]_[service-name]`
- Verify secrets exist: `docker secret ls`
- Check resource availability: `docker node ls`

**Connection Refused**
- Ensure you're using the correct ports (SSL/TLS only)
- Verify certificates are present and valid
- Check if the password is correct with `./get-password.sh`

**Certificate Errors**
- Regenerate certificates: `./generate-secrets.sh`
- Check certificate expiration dates
- Verify file permissions (certificates should be readable, keys should be 600)

### Getting Help

Each service directory contains detailed troubleshooting information in its README.md file. I've tried to anticipate common issues and provide solutions.

## Development vs Production

### Development
I've optimized these configurations for easy development:
- Self-signed certificates (no external CA needed)
- Relaxed certificate validation in examples
- Clear error messages and debugging information

### Production
When moving to production, consider:
- Replace self-signed certificates with CA-signed certificates
- Enable proper certificate validation in clients
- Review resource limits and adjust for your workload
- Implement certificate rotation procedures
- Add monitoring and alerting

## What's Next

I've built this as a foundation that you can extend:

- Add more database services (MongoDB, MySQL, etc.)
- Integrate with service discovery
- Add monitoring and metrics collection  
- Implement automated certificate rotation
- Add backup and recovery procedures

## Contributing

If you find issues or want to add more services, I'd welcome contributions. Each service should follow the same pattern:
- Complete self-containment in its directory
- Encryption enabled by default
- Docker secrets for password management
- Comprehensive documentation
- Easy deployment and management scripts

---

**Note**: I've designed this for Docker Swarm. If you're using Docker Compose or Kubernetes, you'll need to adapt the configurations accordingly.