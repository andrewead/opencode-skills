---
name: mobility-wizeo
description: SSH connection and Docker administration for the Mobility/Wizeo production VM (mobilitydocker, 20.169.214.136). Use when the user needs to connect, inspect, diagnose, monitor, start, restart, or manage Docker containers, volumes, or backups on this machine (mob_app, mob_apache, mob_php, mob_db, mob_dbmt, mob_mongodb, mob_dbbackup, mob_mongobu, mobility, wizeo, wizeoadmin, strong-pm, phpMyAdmin).
---

# mobility-wizeo (VM Mobility/Wizeo)

## Connection

```
ssh mobilitydocker
```

Alias defined in `~/.ssh/config` (Host mobilitydocker → 20.169.214.136, user `mobility-ssh-user`, key `~/.ssh/mobility-ssh-key.pem`).

- User `mobility-ssh-user` is NOT in the `docker` group; use `sudo -n docker ...` (passwordless sudo available).
- Older OpenSSH server on Ubuntu 16.04: add `-o IdentitiesOnly=yes` if not using the alias.

## CRITICAL SAFETY RULES

1. **These are production, business-critical services.** Diagnostics first, always read-only.
2. **Every mutation** (start/stop/restart/recreate/rm/volumes/docker run) **requires explicit user confirmation** before executing.
3. After any change, verify services recovered: container `Up`, ports responding, logs clean.
4. Never stop/restart a container "just to check". If unsure, only inspect.
5. Restart policy of all containers is currently `no` — after any host reboot the stack is DOWN and must be started manually (see Runbook).
6. `mob_app_1` uses strong-pm (`sl-pm`, user `wizeoop`) which supervises 3 Node/FeathersJS apps; restarting it briefly interrupts the API (3000-3005, 8701).
7. Do NOT update/commit anything inside `~/.agents/skills` unless explicitly asked.

## Stack Overview

| Container | Image | Ports (host) | Role |
|---|---|---|---|
| mob_app_1 | mob_app (strong-pm) | 3000-3005, 8701 | API Node/FeathersJS (Sodexo SOAP, 3 apps) |
| mob_apache_1 | mob_apache | 80, 443 | Apache backoffice `wizeoadmin` (vhosts wizeo.ead.agency / wizeo.equilibrio.agency) |
| mob_php_1 | mob_php | 9000 (internal) | PHP-FPM via fcgi |
| mob_db_1 | mariadb | 3306 (internal) | MariaDB (root has password) |
| mob_dbmt_1 | mob_dbmt (phpMyAdmin) | 8080, 8443 | phpMyAdmin frontend |
| mob_mongodb_1 | mongo:3.4 | 27017 (internal) | MongoDB (mobility, mobilitydev, parseenews) |
| mob_dbbackup_1 | ruano84/mysql-backup | — | MySQL backup (daily 07:00) |
| mob_mongobu_1 | ruano84/mongodb-backup:0.1.5 | — | Mongo backup (cron `1 7 * * *`) |

Networks: `mob_default` (172.18.0.0/16, main). Orphaned: `enews_default` (old project, no containers).
Volumes: `mob_*` active; `enews_*` orphaned.
Docker daemon: data-root `/docker` (296 GB), dockerd exposed on `tcp://0.0.0.0:2376` with TLS.

## Diagnostics (read-only)

```bash
ssh mobilitydocker 'sudo -n docker ps -a'
ssh mobilitydocker 'sudo -n docker stats --no-stream'
ssh mobilitydocker 'sudo -n docker network ls && sudo -n docker volume ls'
ssh mobilitydocker 'sudo -n docker inspect -f "{{.Name}} => {{json .HostConfig.RestartPolicy}}" $(sudo -n docker ps -q)'
ssh mobilitydocker 'sudo -n docker logs --tail 50 mob_app_1'
ssh mobilitydocker 'sudo -n docker top mob_app_1'
ssh mobilitydocker 'sudo -n du -sh /docker/volumes/mob_*'   # may be slow on mob_pmsvc
```

Health checks (after any change or for status):

```bash
for p in 443 8080 8443 3000 3001 3002 3003 3004 3005 8701; do \
  echo -n "$p: "; ssh mobilitydocker "sudo -n timeout 6 curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1:$p/ 2>/dev/null || sudo -n timeout 6 curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/ 2>/dev/null"; echo; done
```

DBs:

```bash
ssh mobilitydocker "sudo -n docker exec mob_mongodb_1 mongo --quiet --eval 'db.adminCommand({listDatabases:1}).databases.forEach(d=>print(d.name, d.sizeOnDisk/1048576))'"
```

Certs:

```bash
ssh mobilitydocker 'sudo -n timeout 10 openssl s_client -connect 127.0.0.1:443 -servername wizeo.equilibrio.agency </dev/null | openssl x509 -noout -subject -enddate'
```

## Runbook — start/restart containers (with confirmation)

Safe start order (matches dependencies):

```
mob_mongodb_1 → mob_db_1 → mob_php_1 → mob_apache_1 → mob_app_1 → mob_dbbackup_1 → mob_mongobu_1 → mob_dbmt_1
```

```bash
ssh mobilitydocker 'sudo -n docker start mob_mongodb_1 mob_db_1 mob_php_1 mob_apache_1 mob_app_1 mob_dbbackup_1 mob_mongobu_1 mob_dbmt_1'
```

Verify after starting: `docker ps`, health check ports above, and last 30 lines of `docker logs` for `mob_app_1`, `mob_apache_1`, `mob_db_1`.

Optional resilience hardening (confirm first, no container restart needed — applied live):

```bash
ssh mobilitydocker 'sudo -n docker update --restart unless-stopped $(sudo -n docker ps -q)'
```

## Known Risks / State (as of 2026-08-11)

- **Backups generate locally but FAIL to upload to Azure** (`wizeobackup` blob): SAS token expired 2020-08-05. Logs show `AuthenticationFailed` daily at 07:00 for both dbbackup and mongobu.
- **No restart policy** on any container: host reboot = stack down until manual `docker start`.
- **SSL cert on 8443 (phpMyAdmin) expired** 2021-04-05. Port 443 cert (wizeo.equilibrio.agency) OK until 2026-09-14 (Let's Encrypt).
- **No source of truth**: only `/home/mobilityop/mob/docker-compose.yml` exists (mongodb only); stack was built with individual `docker run`.
- `docker-compose` binary is NOT installed on host.
- Exposed ports: 22, 80, 443, 8080, 8443, 3000-3005, 8701, 2376 (dockerd TLS). Host firewall ACCEPT; relies on Azure NSG. `PasswordAuthentication yes` in sshd.
- Images from 2018-2019; mongo 3.4 is EOL.
