---
name: equilibrio-webhosting
description: SSH connection to the HestiaCP production server at 74.249.148.208. Use when the user needs to manage sites, databases, backups, or security on vm-equilibrrio-webhosting (Azure, Ubuntu 24.04).
---

# equilibrio-webhosting (HestiaCP)

## Connection

```
ssh equilibrio-webhosting
```

## Server Details

- Hostname: hostingpanel.equilibrio.dev
- OS: Ubuntu 24.04 LTS (Azure, centralus)
- Panel: HestiaCP
- IP: 10.0.1.4 (internal), 74.249.148.208 (public)
- Web: Nginx + Apache2 (reverse proxy)
- PHP: 7.1, 7.2, 7.3, 7.4, 8.0, 8.1, 8.2, 8.3

## Disk Layout

| Mount | Size | Usage |
|---|---|---|
| /dev/sda1 (/) | 64 GB (Azure OS disk) | OS + /home (sitios) |
| /dev/sdc1 (/var/www) | 64 GB | Data disk: backups Hestia (~12 G) |
| /mnt (sdb1) | 16 GB | **Ephemeral** de Azure (cloud-init lo monta aquí; se recrea en deallocate) |
| /var/cache/blobfuse | — | bind de `/mnt/blob-cache` (cache de blobfuse) |
| /srv/blob-proyectos/uploads | — | blobfuse2 → container `uploads` |

Nota: `/dev/sdb` es el disco temporal de la VM (D2s_v3), no un data disk. No formatearlo a mano: cloud-init lo recrea/monta en `/mnt` al arrancar. Plan/histórico: `plan-webhosting-disco-y-blob-20261029.md` en Tecnologia/.

## Key Paths

| Path | Purpose |
|---|---|
| /home/{user}/web/{domain}/public_html | Document roots |
| /home/{user}/conf/web/{domain}/ | Nginx/Apache configs |
| /backup | symlink to /var/www/backups |
| /opt/nodejs/bin/node | Node.js v24.16.0 (global) |
| /opt/equilibrio-mu-block-users.php | MU-plugin for REST API hardening |
| /var/log/apache2/domains/ | Access and error logs |
| /etc/blobfuse2/uploads.yaml | Config blobfuse2 (cuenta staequilibrioweb376) |
| /usr/local/sbin/blob-cache-setup.sh | Bind de /mnt/blob-cache → /var/cache/blobfuse (sin formatear) |
| /etc/systemd/system/blob-cache.service | Oneshot: prepara la cache (enabled) |
| /etc/systemd/system/blobfuse-uploads.service | Mount de blobfuse en /srv/blob-proyectos/uploads (enabled) |
| /etc/blobfuse2/{user}.yaml | Config de mount por usuario (subdirectory {user}/{domain}, cache) |
| /etc/systemd/system/blobfuse-{user}.service | Mount por usuario sobre wp-content/uploads (piloto: circuitolider) |
| /usr/local/sbin/blobfuse-health.sh + /etc/blobfuse-mounts.conf | Health check de mounts (unit\|mountpoint) |
| /etc/systemd/system/blobfuse-health.timer | Ejecuta el health check cada 5 min |
| /var/cache/blobfuse/users/{user} | Cache por sitio (discos efímero) |
| /var/www/archive-cleanup-20261029 | Copias retiradas del OS disk (802 M) |
| /usr/local/hestia/data/users/{user}/backup-excludes.conf | Exclusiones de backup (soporta WEB='dominio:ruta') |

## Storage / Backups

- Storage account: `staequilibrioweb376` (StorageV2, LRS). Containers: `uploads`, `proyecto-default`, `backups` (pendiente).
- VM system-assigned identity con `Storage Blob Data Contributor`.
- Soft-delete 30 d + versioning + lifecycle `expire-old-versions-30d`.
- Hestia: `BACKUP_SYSTEM='local'`, retención 1 (`BACKUPS='1'`), cron 05:10. Solo soporta local/ftp/sftp/b2 (no Azure nativo): el envío a Blob es por azcopy.
- Snapshot OS: `osdisk-equilibrio-webhosting-snap-20261029` (borrar tras validar Fase 1).

## Uploads en Blob (Frente B)

- **Piloto:** `circuitolider.equilibrio.dev` (WP, `wp-content/uploads`) + bloque 0 `premiosgenven.equilibrio.dev` (Bedrock, `web/app/uploads`). Mount blobfuse **por usuario** (`blobfuse-circuitolider.service`, `blobfuse-premiosgenven.service`).
- Requisitos: `user_allow_other` en `/etc/fuse.conf`; `~/.blobfuse2` del usuario (el home Hestia es `root:root 751`); cache en `/var/cache/blobfuse/users/{user}`; **`--cleanup-on-start`** en la unit (blobfuse2 falla al reiniciar si la cache no está vacía).
- Backup: `backup-excludes.conf` excluye `uploads` y `uploads.local.bak` (circuitolider: 2.0G → 144M). Las imágenes quedan protegidas por versioning/soft-delete de Blob.
- Health check: `blobfuse-health.timer` cada 5 min; si falta el mount, reinicia el unit.
- **Limitación:** blobfuse2 no soporta `default_permissions` → otro usuario local con la ruta podría escribir. Pendiente evaluar ACLs de traversal.
- Rollback: `systemctl disable --now blobfuse-{user}`, unmount, `mv uploads.local.bak uploads`, quitar exclusión.
- **Rollout:** piloto `circuitolider` (WP) + bloque 0 `premiosgenven` (Bedrock) completados (2026-10-29); siguientes bloques pendientes. `affre-dev` tiene symlink roto de uploads (caso especial).
- Detalle: `frente-b-uploads-blob-20261029.md` en Tecnologia/.

## Firewall

- **Hestia es el dueño único.** `ufw` está `masked`/`inactive` (no reactivar: su `iptables-restore` choca con Hestia).
- IPv4: `hestia-iptables.service` ← `/etc/iptables.rules` (generado por `v-update-firewall` desde las reglas del panel). `INPUT DROP`.
- IPv6: `hestia-iptables6.service` ← `/etc/ip6tables.rules` (DROP por defecto; Hestia no gestiona IPv6).
- Reglas del panel: `/usr/local/hestia/data/firewall/rules.conf` (se editan desde el panel o `v-add-firewall-rule`).
- fail2ban usa `iptables-multiport` (independiente de ufw); cadenas `fail2ban-*`.
- Backup de reglas: `/root/fw-backup-20261029/`.
- Verificar: `sudo iptables -S INPUT` (19 reglas), `systemctl --failed` (vacío), `sudo ufw status` → `inactive`.

## Performance

- **PHP 8.3 tuning:** `/etc/php/8.3/fpm/conf.d/99-performance.ini`
  (`opcache.memory_consumption=512`, `max_accelerated_files=130987`, `interned_strings_buffer=32`, `realpath_cache_size=32M`, `realpath_cache_ttl=600`). Aplicar con `systemctl reload php8.3-fpm`.
- **Page cache (Frente A / A2):** plantilla propia `caching-wp.tpl`/`.stpl` en `/usr/local/hestia/data/templates/web/nginx/` (proxy_cache sobre la zona compartida `cache`; bypass POST/query/wp-admin/wp-login/wp-json/xmlrpc/cart + cookies).
- **Variante `caching-wp-setcookie.tpl`/`.stpl`:** igual pero con `proxy_ignore_headers Set-Cookie` (para sitios con cookie benigna, p. ej. `pll_language` de Polylang en `web.equilibrio.dev`). No usa `proxy_hide_header`, así el login sigue recibiendo sus cookies.
- Aplicar por sitio: `v-change-web-domain-proxy-tpl <user> <domain> caching-wp "<PROXY_EXT>" no` + `nginx -t && systemctl reload nginx`.
  - **Siempre pasar el `PROXY_EXT` actual** (si se omite, el comando lo resetea a una lista corta).
- Rollback: mismo comando con `default`.
- El servidor es **nginx → Apache (proxy) → PHP-FPM**: el cache correcto es `proxy_cache`, **no** `fastcgi_cache`.
- `circuitolider` usa permalinks planos (`?p=`); la plantilla permite cachear `?p=`, `?page_id=` y `?cat=` numéricos.
- **Excepción:** `fevap.equilibrio.dev` queda en `default` porque Royal Elementor Addons emite `wpr_guest_token` aleatorio por request (no cacheable sin romper formularios).
- Estado del rollout: 16 de 17 WordPress cacheados (2026-10-29).
- Verificar: `curl -skI --resolve <domain>:443:10.0.1.4 https://<domain>/ | grep -i x-cache-status` (`MISS`→`HIT`).
- Histórico/detalle: `rendimiento-webhosting-20261029.md`; operación/runbooks: `runbook-webhosting-20261029.md` (en Tecnologia/).

## Key Users

- equilibrio-webhosting-user (admin SSH)
- inexco_user, genven_user, knob_user, merlin_user, lizi_user, cima_user, etc.

## WordPress/Bedrock Sites

| Site | User | Stack |
|---|---|---|
| merlin4ventures.com | merlin_user | Bedrock + Sage |
| premiosgenven.equilibrio.dev | genven_user | Bedrock + Sage |
| affre-dev.equilibrio.dev | brandcrops_user | Bedrock + Sage |
| qa.knob.energy | knob_user | Bedrock + Sage |
| beyond.equilibrio.dev | inexco_user | Laravel + Orchid |
| beyond.winexco.com | inexco_user | Laravel + Orchid |
| liziteayuda.com | lizi_user | WP Tradicional |
| premioscima.com | cima_user | WP Tradicional |
| jbalegal.net | jbalegal_user | WP Tradicional |
| circuitolider.equilibrio.dev | circuitolider_user | WP Tradicional |
| fevap.equilibrio.dev | fevap_user | WP Tradicional |
| fevap.org | fevap_user | WP Tradicional |
| gbvcasadebolsa.com | inexco_user | WP Tradicional |
| web.equilibrio.dev | equilibrio_user | WP Tradicional |
| various static sites | varios | Estatico |

## Common Tasks

- Check disk: `df -h`
- Restart web: `sudo systemctl reload nginx`
- PHP-FPM: per-user sockets in `/run/php/`
- Git: `sudo su -s /bin/bash {user}` then `eval $(ssh-agent -s)` and `ssh-add ~/.ssh/github_hestia_equilibrio`
- WP-CLI: `/usr/local/bin/wp` (use from project directory)
- Check logs: `sudo tail -50 /var/log/apache2/domains/{domain}.error.log`
