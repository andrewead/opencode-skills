---
name: sdx1-ssh
description: SSH connection to the SDX1 production VM (sdx1, Pluxee/Sodexo backoffice) at 52.232.245.230 (Azure, Ubuntu 16.04, Docker). Use when the user needs to connect to, inspect, or run read-only diagnostics on sdx1 prod. PRODUCTION ONLY — do NOT use for vm-sdx1-proxy (nginx, use sdx1-proxy-ssh) or the deallocated centralus ASR replica.
---

# sdx1-ssh (Pluxee/Sodexo — PRODUCTION)

> This is the production VM. Any mutating action requires explicit confirmation.

## Connection

```bash
ssh -i ~/.ssh/sdx1-ssh-user-key.pem \
    -o IdentitiesOnly=yes \
    -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null \
    sdx1-ssh-user@52.232.245.230
```

Recommended alias (not configured yet):

```
Host sdx1
    HostName 52.232.245.230
    User sdx1-ssh-user
    IdentityFile ~/.ssh/sdx1-ssh-user-key.pem
    IdentitiesOnly yes
    ConnectTimeout 15
```

## Properties

| Property | Value |
|---|---|
| Hostname | sdx1 |
| Public IP | 52.232.245.230 |
| FQDN | sdx1.eastus2.cloudapp.azure.com |
| Private IP | 192.168.5.4 |
| User | sdx1-ssh-user (sudo NOPASSWD) |
| SSH Key | ~/.ssh/sdx1-ssh-user-key.pem |
| Resource Group | SDX1 |
| Location | eastus2 |
| Size | Standard_D8s_v3 |
| OS | Ubuntu 16.04 |
| NSG | sdx1-firewall |
| Subscription | Equilibrio Agencia Digital (9aaf3019-6817-458a-9322-42cb21e97c27) |

There is also a deallocated ASR replica named `sdx1` in `SDX1-ASR`
(centralus, 23.100.84.156). Do not connect to it for operations.

## Verify connection

```bash
hostname && whoami && sudo -n true && echo SUDO_OK
sudo -n docker ps --format "{{.Names}}\t{{.Status}}\t{{.Ports}}"
```

## Docker inventory (as of 2026-10)

`sodexo-apache-1`, `sodexo-app-1`, `sodexo-pushservice-1`, `sodexo-redis-1`,
`sodexo-db-1`, `sodexo-devdb-1`, `sodexo-mongodb-1`, `sodexo-mongo-proxy`,
`sodexo-mysql-proxy`.

`sodexo-php-1` is **intentionally stopped** (PHP backoffice out of service).
**Do not start it** without explicit confirmation.

## Gotchas

- The SSH user is `sdx1-ssh-user`. Do NOT use `equilibrio`, `azureuser` or `root`.
- `~/.ssh/sdx1_proxy_key` does **not** authenticate on sdx1 (nor on the proxy).
- `IdentitiesOnly=yes` is required (avoids "too many authentication failures").
- NSG `sdx1-firewall` ends with DenyAll inbound; SSH depends on per-IP rules
  (`temp-ssh-access-179.1.110.67`, `Andrew_allow`). Our egress towards sdx1 is
  `179.1.110.67`. If it changes, review:
  ```bash
  az network nsg rule list -g SDX1 --nsg-name sdx1-firewall -o table
  ```
- Publicly exposed port: 80 only. Ports 443 and 3002 are not reachable from the
  Internet (3002 is limited to a specific source IP).

## Azure fallback (no SSH)

```bash
az vm show -g SDX1 -n sdx1 -d -o table
az network nsg rule list -g SDX1 --nsg-name sdx1-firewall -o table
```

## Not in scope

Cloudflare, the nginx proxy, certificates and application changes.
For the proxy use the `sdx1-proxy-ssh` skill.
