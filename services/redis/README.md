# Redis with TLS Support

This service provides a production-ready Redis 7 instance with TLS encryption enabled and plain text connections disabled.

## Features

- ✅ **TLS Encryption**: TLS 1.2/1.3 required for all connections (port 6380)
- ✅ **Docker Secrets**: Secure password management
- ✅ **Self-Signed Certificates**: CA and server certificates generated automatically
- ✅ **Health Checks**: Built-in monitoring and auto-recovery
- ✅ **Network Flexibility**: Use existing networks or create encrypted overlay
- ✅ **Production Ready**: Memory limits, persistence, and proper configuration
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
./deploy.sh  # Creates 'redis_encrypted' overlay network
```

## Connection Information

- **TLS Port**: localhost:6380
- **Plain Text Port**: Disabled (secure connections only)
- **Password**: Retrieved via `./get-password.sh`
- **TLS**: Required (TLS 1.2/1.3)
- **Max Memory**: 256MB with LRU eviction
- **Persistence**: RDB + AOF enabled

## Connection Examples

### Redis CLI
```bash
# Get the password first
PASSWORD=$(./get-password.sh | grep -v "^🔐\|^====\|^💡\|^🔒\|^📋" | xargs)

# Connect with TLS
redis-cli --tls \
  --cert certs/redis.crt \
  --key certs/redis.key \
  --cacert certs/ca.crt \
  -p 6380 \
  -a $PASSWORD

# Test connection
redis-cli --tls \
  --cert certs/redis.crt \
  --key certs/redis.key \
  --cacert certs/ca.crt \
  -p 6380 \
  -a $PASSWORD \
  ping
```

### Python (redis-py)
```python
import redis
import ssl

# SSL context with client certificates
ssl_context = ssl.create_default_context()
ssl_context.check_hostname = False
ssl_context.verify_mode = ssl.CERT_NONE  # Use CERT_REQUIRED with proper CA
ssl_context.load_cert_chain('certs/redis.crt', 'certs/redis.key')

# Connect to Redis
r = redis.Redis(
    host='localhost',
    port=6380,
    password='[PASSWORD]',
    ssl=True,
    ssl_context=ssl_context
)

# Test connection
print(r.ping())
```

### Node.js (ioredis)
```javascript
const Redis = require('ioredis');
const fs = require('fs');

const redis = new Redis({
  port: 6380,
  host: 'localhost',
  password: '[PASSWORD]',
  tls: {
    key: fs.readFileSync('certs/redis.key'),
    cert: fs.readFileSync('certs/redis.crt'),
    ca: fs.readFileSync('certs/ca.crt'),
    rejectUnauthorized: false  // Use true with proper CA in production
  }
});

// Test connection
redis.ping().then(console.log);
```

### Go (go-redis)
```go
package main

import (
    "crypto/tls"
    "fmt"
    "github.com/go-redis/redis/v8"
    "context"
)

func main() {
    cert, _ := tls.LoadX509KeyPair("certs/redis.crt", "certs/redis.key")
    
    rdb := redis.NewClient(&redis.Options{
        Addr:     "localhost:6380",
        Password: "[PASSWORD]",
        TLSConfig: &tls.Config{
            Certificates: []tls.Certificate{cert},
            InsecureSkipVerify: true, // Use proper CA verification in production
        },
    })

    pong, err := rdb.Ping(context.Background()).Result()
    fmt.Println(pong, err)
}
```

## Management Commands

| Command | Description |
|---------|-------------|
| `./generate-secrets.sh` | Generate password and SSL certificates |
| `./deploy.sh` | Deploy Redis service |
| `./status.sh` | Check service health and status |
| `./get-password.sh` | Retrieve the Redis password |

## Service Management

```bash
# View logs
docker service logs redis-stack_redis

# Scale service (Redis clustering requires additional configuration)
docker service scale redis-stack_redis=1  # Single instance recommended

# Remove service
docker stack rm redis-stack
```

## Security Features

- **TLS Encryption**: All connections encrypted with TLS 1.2/1.3
- **Strong Cipher Suites**: ECDHE-RSA with AES-GCM and ChaCha20-Poly1305
- **Certificate Authority**: Self-signed CA for certificate management
- **Docker Secrets**: Password stored securely, never in environment variables
- **Network Encryption**: Overlay networks encrypted by default
- **Protected Mode**: Redis protected mode enabled
- **No Plain Text**: Port 6379 disabled, only TLS port 6380 available

## SSL Certificates

Generated certificates include:
- **CA Certificate**: `certs/ca.crt` (Certificate Authority)
- **Server Certificate**: `certs/redis.crt` (with SAN for localhost)
- **Private Key**: `certs/redis.key` (Server private key)

The certificates include Subject Alternative Names for:
- `redis` (service name)
- `localhost`
- `127.0.0.1`

## Prerequisites

- Docker Swarm initialized (`docker swarm init`)
- OpenSSL installed for certificate generation
- Redis CLI with TLS support for testing
- Sufficient resources (256MB RAM minimum)

## Configuration Details

### Redis Settings
- **Memory Policy**: `allkeys-lru` with 256MB limit
- **Persistence**: RDB snapshots (900s/1key, 300s/10keys, 60s/10000keys)
- **AOF**: Append-only file enabled with `everysec` fsync
- **TLS**: Only TLS port enabled (6380), plain text disabled
- **Authentication**: Password required for all operations

### TLS Settings
- **Protocols**: TLS 1.2, TLS 1.3
- **Cipher Suites**: Modern ECDHE ciphers with AEAD
- **Server Preference**: Server cipher preference enabled
- **Client Certificates**: Supported but not required

## Troubleshooting

### Service Won't Start
1. Check Docker Swarm: `docker node ls`
2. Verify secrets exist: `docker secret ls`
3. Check certificates: `ls -la certs/`
4. Check service logs: `docker service logs redis-stack_redis`

### Connection Issues
1. Verify TLS certificates: `openssl x509 -in certs/redis.crt -noout -dates`
2. Test with redis-cli: `redis-cli --tls --cert certs/redis.crt --key certs/redis.key --cacert certs/ca.crt -p 6380 -a [PASSWORD] ping`
3. Check password: `./get-password.sh`
4. Verify service health: `./status.sh`

### Certificate Issues
1. Check certificate permissions: `chmod 644 certs/*.crt; chmod 600 certs/*.key`
2. Verify certificate validity: `openssl x509 -in certs/redis.crt -noout -text`
3. Regenerate if expired: `./generate-secrets.sh`

### Memory Issues
1. Monitor memory usage in logs
2. Adjust maxmemory in docker-stack.yml if needed
3. Consider different eviction policies

## Resource Usage

- **Memory**: 256MB reserved, 512MB limit (includes Redis data)
- **CPU**: 0.25 cores reserved, 0.5 cores limit
- **Storage**: Persistent volume for RDB and AOF files
- **Network**: TLS overhead ~5-10% for encryption

## Performance Considerations

- **TLS Overhead**: Slight CPU overhead for encryption/decryption
- **Memory Usage**: 256MB limit with LRU eviction prevents OOM
- **Persistence**: Both RDB and AOF enabled for durability
- **Connection Pooling**: Recommended for high-traffic applications
- **Certificate Caching**: Client certificate validation cached by Redis

## Production Notes

- Replace self-signed certificates with proper CA-signed certificates
- Monitor memory usage and adjust limits as needed
- Consider Redis Cluster for high availability (requires additional configuration)
- Implement proper certificate rotation procedures
- Use connection pooling in client applications
- Monitor TLS handshake performance in high-throughput scenarios