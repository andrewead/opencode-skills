---
name: site-empresaspolar-prod
description: SSH connection to the PRODUCTION VM for the Empresas Polar site (empresaspolar.com, WordPress) at 172.190.223.225 (Azure, Ubuntu 22.04, Apache + PHP 8.1 + MySQL). Use when the user needs to inspect, diagnose, manage, review logs, CPU/IOPS, WP-CLI, plugins, or files on site-empresas-polar-prod. PRODUCTION ONLY — do NOT use for the dev VM (site-empresaspolar-dev) or the Colombia prod VM (site-empresaspolar-colombia).
---

# site-empresaspolar-prod (Empresas Polar — PRODUCTION)

> **This is the production site `empresaspolar.com`.** Be careful with any mutating action.
> There are **separate** hosts for dev (`site-empresaspolar-dev`) and Colombia (`site-empresaspolar-colombia`).
> This skill covers **only** the prod VM at `172.190.223.225`.

## Connection

Preferred (SSH alias):

```
ssh site-empresaspolar-prod
```

Equivalent full command (if the alias is not configured):

```
ssh -i ~/.ssh/site-empresaspolar-prod-key.pem -o IdentitiesOnly=yes \
    site-empresaspolar-prod-user@172.190.223.225
```

SSH alias definition (`~/.ssh/config`):

```
Host site-empresaspolar-prod
    HostName 172.190.223.225
    User site-empresaspolar-prod-user
    IdentityFile ~/.ssh/site-empresaspolar-prod-key.pem
    IdentitiesOnly yes
    ConnectTimeout 15
```

`IdentitiesOnly=yes` is **required**: without it the server returns
`Too many authentication failures` because the SSH agent offers other keys first.

Run a single command without an interactive shell:

```
ssh site-empresaspolar-prod '<command>'
```

## Server Details

| Item | Value |
|---|---|
| Hostname | `site-empresas-polar-prod` |
| IP (public) | `172.190.223.225` |
| OS | Ubuntu 22.04.4 LTS (Azure kernel 6.8) |
| Region | eastus (`ep-prod.eastus.cloudapp.azure.com`) |
| SSH user | `site-empresaspolar-prod-user` |
| sudo | NOPASSWD (no password prompt) |
| Stack | Apache2 + PHP 8.1 (FPM) + MySQL |
| Web server | Apache only (no Nginx) |
| Apache run user | `ep-prod` (uid 1002, member of `sudo`) |
| Site | `empresaspolar.com` — WordPress (traditional, not Bedrock) |

## Disk Layout

| Mount | Size | Usage | Purpose |
|---|---|---|---|
| `/dev/root` (`/`) | 29 GB | ~54% | OS |
| `/dev/sdb1` (`/data`) | 251 GB | ~42% | Site + logs + backups |

## Key Paths

| Path | Purpose |
|---|---|
| `/data/www` | WordPress root (DocumentRoot) |
| `/data/www/wp-config.php` | WP config (`WP_DEBUG` / `WP_DEBUG_LOG` must be `false`) |
| `/data/www/wp-content` | Themes, plugins, uploads |
| `/data/log` | App logs (owner `ep-prod`) |
| `/data/backupSite` | Site backups |
| `/data/www_backup_staging` | Staging backup copy |
| `/data/polarback.sql.gz` | Legacy DB dump (~90 MB) |
| `/etc/apache2/sites-enabled/ep-prod.conf` | Apache vhost (`ep-prod.eastus.cloudapp.azure.com`) |
| `/etc/php/8.1/fpm/pool.d/www.conf` | PHP-FPM pool (`max_children=24`, `max_requests=500`) |
| `/etc/php/8.1/mods-available/opcache.ini` | OPCache (JIT **off**) |
| `/var/log/apache2/ep-prod-access_log` | Access log |
| `/var/log/apache2/ep-prod-error_log` | Error log |
| `/usr/local/bin/wp` | WP-CLI (run as the site owner, see below) |

## Common Tasks

- System health: `uptime; free -h; df -h / /data`
- Top processes: `top -b -n1 | head -20`
- Disk / IOPS pressure: `iostat -x 1 3`
- Apache status: `sudo systemctl status apache2`
- PHP-FPM status and pool: `sudo systemctl status php8.1-fpm`
- Reload web (low-risk): `sudo systemctl reload apache2`
- Error log tail: `sudo tail -50 /var/log/apache2/ep-prod-error_log`
- Access log (top URLs):
  `sudo awk '{print $7}' /var/log/apache2/ep-prod-access_log | sort | uniq -c | sort -rn | head`
- PHP-FPM slow log / worker usage: `sudo systemctl status php8.1-fpm` and check `www.conf` pool settings
- WP-CLI (must run as the site owner from the WP root):
  `sudo -u ep-prod wp plugin list --path=/data/www`
  `sudo -u ep-prod wp core version --path=/data/www`
  `sudo -u ep-prod wp option get siteurl --path=/data/www`
- Check debug logging is off:
  `grep -E 'WP_DEBUG|WP_DEBUG_LOG' /data/www/wp-config.php`
- Check for oversized logs (a 45 GB `debug.log` caused an outage on 2026-09-23):
  `sudo find /data -xdev -type f -size +1G -exec ls -lh {} \;`
  `ls -lh /data/www/wp-content/debug.log`
- MySQL: use the DB creds from `/data/www/wp-config.php`; `root` has no passwordless socket login:
  `sudo -u ep-prod wp db query "SHOW DATABASES;" --path=/data/www`

## Production Warnings (from RCA 2026-09-23)

- **Never enable `WP_DEBUG` / `WP_DEBUG_LOG` in production.** A 45 GB `wp-content/debug.log`
  (WPML `PHP Deprecated` notices written on every request) saturated disk IOPS and kept CPU ~99% for 20h.
- **OPCache JIT must stay `off`.** The JIT buffer caused recurrent PHP-FPM segfaults on PHP 8.1.2.
- `max_children=24` in the PHP-FPM pool is the tuned value; do not raise infrastructure before checking the app.
- 43 plugins are active with overlapping roles (2 WAF, 2 cache, 3 Mailchimp, redundant builders/sliders).
  The landing `/arranca-el-programa-1-000-empresas-de-empresas-polar/` is ~35% of traffic and is not effectively cached.
- Before scaling the VM, verify the application layer (logging, plugins, page cache).

Reference: `Documents/Equilibrio/Polar/RCA-site-empresas-polar-prod-20260923.md`
