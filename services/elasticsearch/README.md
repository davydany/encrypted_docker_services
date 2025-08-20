# Elasticsearch with TLS Encryption

This service provides a production-ready Elasticsearch 8.11 instance with X-Pack Security and TLS encryption enabled by default.

## Features

- ✅ **TLS Encryption**: HTTPS enabled with X-Pack Security
- ✅ **Docker Secrets**: Secure password management for elastic user
- ✅ **Self-Signed Certificates**: CA and server certificates generated automatically
- ✅ **Health Checks**: Built-in cluster monitoring and auto-recovery
- ✅ **Network Flexibility**: Use existing networks or create encrypted overlay
- ✅ **Production Ready**: Resource limits, memory lock, and proper Java heap sizing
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
./deploy.sh  # Creates 'elasticsearch_encrypted' overlay network
```

## Connection Information

- **HTTP API**: https://localhost:9200
- **Transport**: localhost:9300 (internal cluster communication)
- **Username**: elastic
- **Password**: Retrieved via `./get-password.sh`
- **SSL**: Required (HTTPS only)
- **Cluster**: Single-node configuration

## Connection Examples

### cURL Commands
```bash
# Get the password first
PASSWORD=$(./get-password.sh | grep -v "^🔐\|^====\|^💡\|^🔒\|^📋" | xargs)

# Basic cluster info
curl -k -u elastic:$PASSWORD https://localhost:9200

# Cluster health
curl -k -u elastic:$PASSWORD https://localhost:9200/_cluster/health

# Create an index
curl -k -u elastic:$PASSWORD -X PUT https://localhost:9200/test-index

# Search
curl -k -u elastic:$PASSWORD https://localhost:9200/_search
```

### Python (elasticsearch client)
```python
from elasticsearch import Elasticsearch
import ssl

# Disable SSL warnings for self-signed certificates
import urllib3
urllib3.disable_warnings()

es = Elasticsearch(
    ['https://localhost:9200'],
    basic_auth=('elastic', '[PASSWORD]'),
    verify_certs=False,  # Use True with proper CA in production
    ssl_show_warn=False
)

# Test connection
print(es.info())
```

### Node.js (@elastic/elasticsearch)
```javascript
const { Client } = require('@elastic/elasticsearch');

const client = new Client({
  node: 'https://localhost:9200',
  auth: {
    username: 'elastic',
    password: '[PASSWORD]'
  },
  tls: {
    rejectUnauthorized: false  // Use proper CA in production
  }
});

// Test connection
client.info().then(console.log);
```

## Management Commands

| Command | Description |
|---------|-------------|
| `./generate-secrets.sh` | Generate password and SSL certificates |
| `./deploy.sh` | Deploy Elasticsearch service |
| `./status.sh` | Check service health and cluster status |
| `./get-password.sh` | Retrieve the elastic user password |

## Service Management

```bash
# View logs
docker service logs elasticsearch-stack_elasticsearch

# Scale service (add more nodes)
docker service scale elasticsearch-stack_elasticsearch=3

# Remove service
docker stack rm elasticsearch-stack
```

## Security Features

- **X-Pack Security**: Authentication and authorization enabled
- **TLS Encryption**: All HTTP and transport communication encrypted
- **Certificate Authority**: Self-signed CA for certificate management
- **Docker Secrets**: Password stored securely, never in environment variables
- **Network Encryption**: Overlay networks encrypted by default
- **Memory Lock**: Prevents elasticsearch memory from being swapped

## SSL Certificates

Generated certificates include:
- **CA Certificate**: `certs/ca.crt` (Certificate Authority)
- **Server Certificate**: `certs/elasticsearch.crt` (with SAN for localhost)
- **Private Key**: `certs/elasticsearch.key` (Server private key)

The certificates include Subject Alternative Names for:
- `elasticsearch` (service name)
- `localhost`
- `127.0.0.1`

## Prerequisites

- Docker Swarm initialized (`docker swarm init`)
- OpenSSL installed for certificate generation
- Sufficient resources (768MB RAM minimum)
- `vm.max_map_count=262144` (for Elasticsearch)

### Set vm.max_map_count
```bash
# Temporary (until reboot)
sudo sysctl -w vm.max_map_count=262144

# Permanent
echo 'vm.max_map_count=262144' | sudo tee -a /etc/sysctl.conf
```

## Troubleshooting

### Service Won't Start
1. Check Docker Swarm: `docker node ls`
2. Verify secrets exist: `docker secret ls`
3. Check vm.max_map_count: `sysctl vm.max_map_count`
4. Check service logs: `docker service logs elasticsearch-stack_elasticsearch`

### Memory Issues
1. Ensure memory lock is working: Check logs for memory lock warnings
2. Adjust Java heap size in `docker-stack.yml` (`ES_JAVA_OPTS`)
3. Increase Docker resources if needed

### Certificate Issues
1. Verify certificates exist: `ls -la certs/`
2. Check certificate validity: `openssl x509 -in certs/elasticsearch.crt -noout -dates`
3. Regenerate if needed: `./generate-secrets.sh`

### Connection Issues
1. Test with curl: `curl -k -u elastic:[PASSWORD] https://localhost:9200`
2. Check cluster health: `./status.sh`
3. Verify password: `./get-password.sh`

## Resource Usage

- **Memory**: 768MB reserved, 1GB limit (includes Java heap)
- **CPU**: 0.25 cores reserved, 0.5 cores limit
- **Storage**: Persistent volume for data and indexes
- **Java Heap**: 512MB (configurable via ES_JAVA_OPTS)

## Configuration Details

### X-Pack Security Settings
- HTTP SSL enabled with server certificates
- Transport SSL enabled for inter-node communication
- Certificate-based verification
- Strong cipher suites and TLS 1.2+ only

### Cluster Configuration
- Single-node discovery mode
- Memory lock enabled to prevent swapping
- Proper logging and error handling
- Health checks for Docker Swarm orchestration