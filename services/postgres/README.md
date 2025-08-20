# PostgreSQL with Encryption in Transit

This service provides a production-ready PostgreSQL 16 instance with SSL/TLS encryption enabled by default.

## Features

- ✅ **Encryption in Transit**: SSL/TLS 1.2/1.3 required for all connections
- ✅ **Docker Secrets**: Secure password management
- ✅ **Health Checks**: Built-in monitoring and auto-recovery  
- ✅ **Network Flexibility**: Use existing networks or create encrypted overlay
- ✅ **Production Ready**: Resource limits, restart policies, and logging
- ✅ **Self-Contained**: All scripts and configs in this directory

## Quick Start

```bash
# 1. Generate secrets and SSL certificates
./generate-secrets.sh

# 2. Deploy the service
./deploy.sh

# 3. Check status
./status.sh

# 4. Get the password
./get-password.sh
```

## Network Configuration

### Use Existing Network
```bash
export DOCKER_NETWORK=my_production_network
./deploy.sh
```

### Use Default Encrypted Network
```bash
./deploy.sh  # Creates 'postgres_encrypted' overlay network
```

## Connection Information

- **Host**: localhost
- **Port**: 5432  
- **Database**: postgres
- **Username**: postgres
- **Password**: Retrieved via `./get-password.sh`
- **SSL**: Required (sslmode=require)

## Connection Examples

### psql Command Line
```bash
# Get the password first
PASSWORD=$(./get-password.sh | grep -v "^🔐\|^====\|^💡\|^🔒" | xargs)

# Connect with SSL
psql "postgresql://postgres:$PASSWORD@localhost:5432/postgres?sslmode=require"
```

### Connection String
```
postgresql://postgres:[PASSWORD]@localhost:5432/postgres?sslmode=require
```

### Python (psycopg2)
```python
import psycopg2

conn = psycopg2.connect(
    host="localhost",
    port=5432,
    database="postgres", 
    user="postgres",
    password="[PASSWORD]",
    sslmode="require"
)
```

## Management Commands

| Command | Description |
|---------|-------------|
| `./generate-secrets.sh` | Generate password and SSL certificates |
| `./deploy.sh` | Deploy PostgreSQL service |
| `./status.sh` | Check service health and status |
| `./get-password.sh` | Retrieve the database password |

## Service Management

```bash
# View logs
docker service logs postgres-stack_postgres

# Scale service (if needed)
docker service scale postgres-stack_postgres=2

# Remove service
docker stack rm postgres-stack
```

## Security Features

- **SSL/TLS Encryption**: All connections encrypted with TLS 1.2/1.3
- **Strong Ciphers**: HIGH:MEDIUM:+3DES:!aNULL cipher suite
- **Docker Secrets**: Password stored securely, never in environment variables
- **Network Encryption**: Overlay networks encrypted by default
- **Self-Signed Certificates**: Generated automatically for development/testing

## Prerequisites

- Docker Swarm initialized (`docker swarm init`)
- OpenSSL installed for certificate generation
- Sufficient resources (512MB RAM minimum)

## Troubleshooting

### Service Won't Start
1. Check Docker Swarm: `docker node ls`
2. Verify secrets exist: `docker secret ls`
3. Check service logs: `docker service logs postgres-stack_postgres`

### Connection Issues
1. Verify SSL certificates: `ls -la server.crt server.key`
2. Test health: `./status.sh`
3. Check password: `./get-password.sh`

### Permission Errors
1. Ensure scripts are executable: `chmod +x *.sh`
2. Check certificate permissions: `chmod 600 server.key; chmod 644 server.crt`

## Resource Usage

- **Memory**: 512MB reserved, 1GB limit
- **CPU**: 0.25 cores reserved, 0.5 cores limit
- **Storage**: Persistent volume for data

## Configuration

The service uses a custom `postgresql.conf` with optimized SSL settings. The configuration includes:
- SSL enabled with strong cipher suites
- Connection logging for errors
- Timezone set to UTC
- English text search configuration