---
name: site-empresaspolar-dev
description: SSH connection to the DEVELOPMENT VM for the Empresas Polar site (ep-dev.eastus.cloudapp.azure.com, WordPress) at 172.174.40.212 (Azure, Ubuntu 22.04, Apache 2.4 + PHP 8.1 + MySQL). Use when the user needs to inspect, diagnose, test, deploy, or manage the Empresas Polar dev site, run WP-CLI, review logs, or work on files under /data/www. DEV ONLY — do NOT use for production (site-empresaspolar-prod, empresaspolar.com) or the Colombia VM (site-empresaspolar-colombia).
---

# site-empresaspolar-dev (Empresas Polar — DEVELOPMENT)

> **This is the development site `ep-dev.eastus.cloudapp.azure.com`.** Mutations are
> generally acceptable here, but everything is shared: prefer a backup/snapshot before
> large changes and never touch production from this host.
> Production is a **separate** VM (`site-empresaspolar-prod`, `172.190.223.225`) and
> Colombia is another (`site-empresaspolar-colombia`).
> This skill covers **only** the dev VM at `172.174.40.212`.

## Connection

Preferred (SSH alias):

```
ssh site-empresaspolar-dev
```

Equivalent full command (if the alias is not configured):

```
ssh -i ~/.ssh/site-empresaspolar-dev-key.pem -o IdentitiesOnly=yes \
    site-empresaspolar-dev-user@172.174.40.212
```

SSH alias definition (`~/.ssh/config`):

```
Host site-empresaspolar-dev
    HostName 172.174.40.212
    User site-empresaspolar-dev-user
    IdentityFile ~/.ssh/site-empresaspolar-dev-key.pem
    IdentitiesOnly yes
    ConnectTimeout 15
```

`IdentitiesOnly=yes` is **required**: without it the server returns
`Too many authentication failures` because the SSH agent offers other keys first.

Access to the VM is granted through **Azure JIT (Just-In-Time)** — if a connection is
refused, the JIT/NSG rule may have expired and needs to be re-requested in the portal.

Run a single command without an interactive shell:

```
ssh site-empresaspolar-dev '<command>'
```

## Server Details

| Item | Value |
|---|---|
| Hostname | `site-empresas-polar-dev` |
| IP (public) | `172.174.40.212` |
| Site URL | `https://ep-dev.eastus.cloudapp.azure.com` |
| OS | Ubuntu 22.04.4 LTS (jammy, Azure kernel) |
| Region | eastus (`ep-dev.eastus.cloudapp.azure.com`) |
| SSH user | `site-empresaspolar-dev-user` |
| sudo | NOPASSWD (no password prompt) |
| Stack | Apache 2.4.52 + PHP 8.1.2 (FPM) + MySQL |
| Web server | Apache only (no Nginx) |
| Apache run user | `ep-dev` (uid 1002) |
| Site | WordPress 7.1 (traditional, not Bedrock) |
| Active plugins | 46 |

## Disk & Memory

| Mount | Size | Usage | Purpose |
|---|---|---|---|
| `/dev/root` (`/`) | 29 GB | ~30% | OS |
| `/dev/sdb1` (`/data`) | 251 GB | ~5% | Site + logs + backups |

- RAM: ~3.8 GiB total, **no swap**. Keep an eye on it when running heavy CLI/importer tasks.

## Key Paths

| Path | Purpose |
|---|---|
| `/data/www` | WordPress root (DocumentRoot, owner `ep-dev`) |
| `/data/www/wp-config.php` | WP config (DB `ep_dev`, prefix `wp_`) |
| `/data/www/wp-content` | Themes, plugins, uploads |
| `/data/log/httpd/access_log` | Apache access log (vhost-scoped) |
| `/data/log/httpd/error_log` | Apache error log (vhost-scoped) |
| `/etc/apache2/sites-enabled/ep-dev.conf` | Apache vhost (`ep-dev.eastus.cloudapp.azure.com`) |
| `/etc/php/8.1/fpm/pool.d/www.conf` | PHP-FPM pool (`user=ep-dev`, `max_children=5`) |
| `/usr/local/bin/wp` | WP-CLI (run as `ep-dev` from the WP root) |

`/var/www/html` also exists (Apache default) but is **not** the site — the vhost serves `/data/www`.

## FTP (vsftpd)

FTP is provided by **vsftpd** (active/enabled, listening on `:21`), homologated with
production on 2026-09-30 (see `Documents/Equilibrio/Polar/homologacion-ftp-permisos-dev-prod-20260930.md`).

| Item | Value |
|---|---|
| Server | vsftpd 3.0.5 |
| Config | `/etc/vsftpd.conf` (backup: `/data/opencode-homolog/vsftpd.conf.bak-*`) |
| Login user | `ep-dev` (system password; `anonymous_enable=NO`) |
| Root after login | `/data/www/` (`local_root`) |
| `write_enable` | `YES` (uploads allowed) |
| Encryption | `ssl_enable=NO` — plain FTP (same as PROD) |
| Passive | `pasv_enable=YES`, `pasv_address=172.174.40.212`, ports `40000-40100`, `pasv_promiscuous=YES` |
| Chroot list | `/etc/vsftpd.chroot_list` (empty) |
| `hide_file` | `{.*}` |

- The passive range must be open locally: `sudo ufw status | grep 40000` (rule `40000:40100/tcp`).
  Azure NSG `site-empresas-polar-nsg` is **shared with prod** and already allows `21` and
  `40000-40100`; port 21 is restricted at the NSG to a list of team IPs.
- Restart after changes: `sudo systemctl restart vsftpd`.

## Permissions pattern (`/data/www`)

Homologated with prod:

- `/data/www` → `root:root 755`; everything else → `ep-dev:ep-dev`.
- Directories `755`; `775` only for `wp-content/{themes,plugins,uploads}` (top level) and the
  whole `wp-content/uploads/**` subtree.
- Files `644`; `664` only inside `wp-content/uploads/`.

## Common Tasks

- System health: `uptime; free -h; df -h / /data`
- Top processes: `top -b -n1 | head -20`
- Apache status: `sudo systemctl status apache2`
- PHP-FPM status: `sudo systemctl status php8.1-fpm`
- Reload web (low-risk): `sudo systemctl reload apache2`
- Error log tail: `sudo tail -50 /data/log/httpd/error_log`
- Access log (top URLs):
  `sudo awk '{print $7}' /data/log/httpd/access_log | sort | uniq -c | sort -rn | head`
- WordPress version: `sudo -u ep-dev wp core version --skip-plugins --path=/data/www`
- Site URL: `sudo -u ep-dev wp option get siteurl --skip-plugins --path=/data/www`
- Plugin list: `sudo -u ep-dev wp plugin list --skip-plugins --path=/data/www`
- DB via WP-CLI: `sudo -u ep-dev wp db query "SHOW TABLES;" --skip-plugins --path=/data/www`
  (DB creds live in `/data/www/wp-config.php`; DB name `ep_dev`)

## DEV Warnings & Gotchas

- **WP-CLI must use `--skip-plugins` on this host.** Without it, `wp` aborts with a
  fatal from WP Rocket at `wp-content/plugins/wp-rocket/inc/ThirdParty/Plugins/CDN/Cloudflare.php:496`
  (`substr(): Argument #1 ($string) must be of type string, int given`). Reproduced on
  every `wp option get` / `wp plugin list`. Use `--skip-plugins` for CLI work.
- **Logs can grow large.** At last check `error_log` was ~1.6 GB and `access_log` ~295 MB
  under `/data/log/httpd/`. Rotate/truncate before they fill `/data`.
- **PHP-FPM pool is small** (`max_children=5`); a load test here will hit the ceiling fast
  and is not representative of production capacity.
- `WP_DEBUG` is `false` and no `wp-content/debug.log` exists — keep it that way.
- Long uptime (500+ days) at last check; a reboot may be pending for kernel/security updates.
- This host is **not** production: do not copy dev DB/config assumptions onto prod, and do
  not use this skill to reach `empresaspolar.com` (use `site-empresaspolar-prod`).
