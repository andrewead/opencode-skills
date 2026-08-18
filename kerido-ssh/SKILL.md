---
name: kerido-ssh
description: SSH connection to Kerido App production and development VMs. Use when the user needs to connect, inspect, diagnose, monitor, or manage Docker containers, deploy applications, or troubleshoot issues on vm-keridoapp-prod (64.236.21.68) or vm-keridoapp-dev (4.153.127.120).
---

# kerido-ssh

## Overview

SSH access to Kerido App VMs for Docker container management, application deployment, and infrastructure troubleshooting. Two environments available: **Production** and **Development**.

---

## Environments

### Production (vm-keridoapp-prod)

```
ssh kerido-prod
```

| Property | Value |
|----------|-------|
| Hostname | vm-keridoapp-prod |
| Public IP | 64.236.21.68 |
| Private IP | 10.1.1.4 |
| User | kerido-azure-user-prod |
| SSH Key | ~/.ssh/vm-keridoapp-prod-key.pem |
| Resource Group | RG-KERIDOAPP-PROD |
| Location | centralus |
| Size | Standard_D2s_v4 |
| Subscription | Kerido App (17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d) |

### Development (vm-keridoapp-dev)

```
ssh kerido-dev
```

| Property | Value |
|----------|-------|
| Hostname | vm-keridoapp-dev |
| Public IP | 4.153.127.120 |
| User | kerido-azure-user |
| SSH Key | ~/.ssh/vm-keridoapp-dev-key.pem |
| Resource Group | RG-KERIDOAPP-DEV |
| Location | eastus2 |
| Size | Standard_B2s |
| Subscription | Kerido App (17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d) |

---

## SSH Config Aliases

Already configured in `~/.ssh/config`:

```
Host kerido-prod
    HostName 64.236.21.68
    User kerido-azure-user-prod
    IdentityFile ~/.ssh/vm-keridoapp-prod-key.pem
    IdentitiesOnly yes

Host kerido-dev
    HostName 4.153.127.120
    User kerido-azure-user
    IdentityFile ~/.ssh/vm-keridoapp-dev-key.pem
    IdentitiesOnly yes
```

---

## Stack Overview (Production)

| Container | Image | Ports | Role |
|-----------|-------|-------|------|
| nginx-proxy-prod | nginx:1.25-alpine | 80, 443 | Reverse proxy, SSL termination |
| kerido-web-prod-c | acrkeridoprod.azurecr.io/kerido-web-prod | 3000 (internal) | Frontend (Next.js) |
| kerido-api-prod-c | acrkeridoprod.azurecr.io/kerido-api-prod | 3000 (internal) | API (NestJS) |
| kerido-bo-prod-c | acrkeridoprod.azurecr.io/kerido-bo-prod | 3000 (internal) | Backoffice (Next.js) |
| postgres-db-prod | postgres:15-alpine | 5432 (127.0.0.1) | PostgreSQL database |
| redis-cache-prod | redis:7-alpine | 6379 (internal) | Redis cache |

**Network:** app-network-prod (bridge)
**Compose file:** /opt/keridoapp/docker-compose.yml

---

## Key Paths

### Production

| Path | Purpose |
|------|---------|
| /opt/keridoapp/docker-compose.yml | Docker Compose definition |
| /opt/keridoapp/nginx.conf | Nginx reverse proxy config |
| /var/www/certbot | Certbot webroot for SSL challenges |
| /etc/letsencrypt/ | SSL certificates (Let's Encrypt) |
| /mnt/prod-data/postgres | PostgreSQL data volume |
| /mnt/prod-data/redis | Redis data volume |

### Development

| Path | Purpose |
|------|---------|
| /opt/keridoapp/ | Docker Compose and configs |

---

## Common Tasks

### Diagnostics (read-only)

```bash
# Check running containers
ssh kerido-prod 'docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'

# View container logs (last 50 lines)
ssh kerido-prod 'docker logs --tail 50 kerido-api-prod-c'

# Check resource usage
ssh kerido-prod 'docker stats --no-stream'

# Check disk usage
ssh kerido-prod 'df -h'

# Check SSL certificate status
ssh kerido-prod 'echo | openssl s_client -servername keridoapp.com -connect keridoapp.com:443 2>/dev/null | openssl x509 -noout -dates'

# List Certbot certificates
ssh kerido-prod 'sudo certbot certificates'
```

### Docker Management

```bash
# Restart a container
ssh kerido-prod 'docker restart kerido-api-prod-c'

# Stop a container
ssh kerido-prod 'docker stop kerido-web-prod-c'

# Start a container
ssh kerido-prod 'docker start kerido-web-prod-c'

# View container inspect (JSON)
ssh kerido-prod 'docker inspect kerido-api-prod-c'

# Execute command in container
ssh kerido-prod 'docker exec -it kerido-api-prod-c sh'

# Check container logs (follow)
ssh kerido-prod 'docker logs -f kerido-api-prod-c'
```

### Application Management

```bash
# Redeploy from Azure Container Registry
cd /opt/keridoapp
docker compose pull kerido-api-prod
docker compose up -d kerido-api-prod

# View nginx config
ssh kerido-prod 'cat /opt/keridoapp/nginx.conf'

# Test nginx config
ssh kerido-prod 'docker exec nginx-proxy-prod nginx -t'

# Reload nginx (without restart)
ssh kerido-prod 'docker exec nginx-proxy-prod nginx -s reload'
```

### SSL/Certbot

```bash
# Renew all certificates
ssh kerido-prod 'sudo certbot renew --webroot -w /var/www/certbot --force-renewal'

# Renew specific domain
ssh kerido-prod 'sudo certbot certonly --webroot -w /var/www/certbot -d keridoapp.com --force-renewal'

# Check certificate expiry
ssh kerido-prod 'echo | openssl s_client -servername keridoapp.com -connect keridoapp.com:443 2>/dev/null | openssl x509 -noout -dates'

# View certbot logs
ssh kerido-prod 'sudo tail -50 /var/log/letsencrypt/letsencrypt.log'
```

---

## CRITICAL SAFETY RULES

1. **These are production, business-critical services.** Diagnostics first, always read-only.
2. **Every mutation** (restart/redeploy/stop) **requires explicit user confirmation** before executing.
3. After any change, verify services recovered: container `Up`, ports responding, logs clean.
4. Never stop/restart a container "just to check". If unsure, only inspect.
5. SSL certificates auto-renew via certbot timer. Manual renewal only when debugging issues.
6. Do NOT update/commit anything inside `~/.agents/skills` unless explicitly asked.

---

## Domains

### Production (keridoapp.com)

| Domain | Service |
|--------|---------|
| keridoapp.com | Frontend (Next.js) |
| keridoapi-prod.keridoapp.com | API (NestJS) |
| admin-panel.keridoapp.com | Backoffice (Next.js) |
| politicas-de-privacidad.keridoapp.com | Privacy Policy (Azure Blob) |
| terminos-y-condiciones.keridoapp.com | Terms & Conditions (Azure Blob) |

### Development

| Domain | Service |
|--------|---------|
| 4.153.127.120 | Dev VM direct access |

---

## Azure Resources

### NSG Rules (Production)

| Rule | Priority | Access | Source | Port |
|------|----------|--------|--------|------|
| Allow-SSH-Andrew | 100 | Allow | 179.1.233.37, 179.1.110.67 | 22 |
| Allow-Http | 110 | Allow | * | 80 |
| Allow-Https | 120 | Allow | * | 443 |

### NSG Rules (Development)

| Rule | Priority | Access | Source | Port |
|------|----------|--------|--------|------|
| Allow-SSH-Andrew | 100 | Allow | 190.97.253.76, 179.1.110.67 | 22 |
| Allow-Http | 110 | Allow | * | 80 |
| Allow-Https | 120 | Allow | * | 443 |

---

## Quick Links

- **Production Portal:** https://portal.azure.com/#@/resource/subscriptions/17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d/resourceGroups/RG-KERIDOAPP-PROD/providers/Microsoft.Compute/virtualMachines/vm-keridoapp-prod
- **Development Portal:** https://portal.azure.com/#@/resource/subscriptions/17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d/resourceGroups/RG-KERIDOAPP-DEV/providers/Microsoft.Compute/virtualMachines/vm-keridoapp-dev
- **Azure Portal (Kerido App):** https://portal.azure.com/#@/resource/subscriptions/17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d/overview
