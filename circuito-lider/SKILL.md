---
name: circuito-lider
description: SSH connection to the Circuito Líder shared hosting account on HostGator (gator4056.hostgator.com, 192.185.16.112, port 2222, user circuito). Use when the user needs to connect, inspect, diagnose, back up, or manage the WordPress sites circuitolider.com, lider.circuitolider.com, app.circuitolider.com and the api.circuitolider.com API, or when working with the "Circuito Lider" project.
---

# circuito-lider (HostGator shared hosting)

## Connection

```bash
ssh circuito-lider
```

Alias defined in `~/.ssh/config` (Host `circuito-lider` → `192.185.16.112:2222`, user `circuito`, key `~/.ssh/circuito-lider-key`).

Without the alias:

```bash
ssh -p 2222 -i ~/.ssh/circuito-lider-key -o IdentitiesOnly=yes circuito@192.185.16.112
```

- `IdentitiesOnly=yes` is REQUIRED (or use the alias). Without it the SSH agent offers every key and the server returns `Too many authentication failures`.
- The key must be `chmod 600`.
- The correct user is `circuito`. `circuito-lider-user`, `circuitolider_equilibrio` and `circuitolider_user` are NOT valid on this server.
- All credentials (SSH, MySQL, WordPress paths) are documented in `CREDENCIALES.md` in this folder.

## Server Details

- Host: gator4056.hostgator.com (`circuito` account)
- Public IP: 192.185.16.112, SSH port 2222
- OS: AlmaLinux/RHEL 9.x (kernel 5.14, x86_64)
- Home: `/home2/circuito`
- Panel: cPanel (`~/.cpanel`)
- Web: Apache + PHP-FPM, PHP 8.3.33 (`/usr/local/bin/php`)
- MySQL: local socket, `localhost`
- WP-CLI 2.9.0 (`/usr/local/bin/wp`, use with `--allow-root` when needed)

## Sites / Document Roots

| Domain | Docroot |
|---|---|
| circuitolider.com (principal) | `/home2/circuito/public_html` |
| lider.circuitolider.com | `/home2/circuito/lider.circuitolider.com` |
| app.circuitolider.com | `/home2/circuito/app.circuitolider.com` |
| api.circuitolider.com (API Laravel) | `/home2/circuito/api.circuitolider.com` |

Main site: WordPress 6.8.1, DB `circuito_web`, prefix `wp_`, `siteurl`/`home` = `https://circuitolider.com`.
The API docroot has `storage -> /home2/circuito/api/circuito-lider-api/storage/app/public`.

## Common Tasks

```bash
# WordPress
ssh circuito-lider 'cd ~/public_html && wp core version --allow-root'
ssh circuito-lider 'cd ~/public_html && wp plugin list --fields=name,status,version --allow-root'
ssh circuito-lider 'cd ~/public_html && wp option get siteurl --allow-root'

# MySQL (credentials in ~/.my.cnf)
ssh circuito-lider 'mysql circuito_web -e "SHOW TABLES;"'
# NEVER write a dump on the server (quota!) — stream it to your machine:
ssh circuito-lider 'mysqldump circuito_web | gzip' > ~/circuito_web_$(date +%F).sql.gz
ssh circuito-lider 'tar -czf - ~/public_html 2>/dev/null' > ~/public_html_$(date +%F).tar.gz

# Logs / disk
ssh circuito-lider 'tail -50 ~/public_html/error_log'
ssh circuito-lider 'quota -s; df -h ~'
ssh circuito-lider 'crontab -l'
```

## Disk / Quota — CRITICAL

**The account is at ~96% of its 100 GB quota (~2.3 GB free as of 2026-09-28).**

| Consumer | Size |
|---|---|
| `~/mail/circuitolider.com` | **76 GB** (accumulated mail; top: soledad.gomez 17G, produccionlider 15G, carlos.lopez 13G, rrhh 12G) |
| `public_html/wp-content/ai1wm-backups` | **11 GB** (5 old `.wpress` backups, Jan 2025 → Feb 2026) |
| `public_html/wp-content/uploads` | 2.1 GB |
| `~/api` (Laravel) | 2.1 GB |
| `~/respaldo_wp_mayo_2020` | 1.5 GB |
| `~/respaldo-junio` | 698 MB |
| `~/tmp` | 636 MB |

Rules:
1. **Never write a backup on the server** (`mysqldump > file`, `tar -czf`, AI1WM local
   exports). There is no room; exceeding the quota can block writes and take the site down.
   Always **stream** to your machine (see examples above).
2. The pre-existing `~/circuito_web.*.sql.gz` files are **48–51 bytes** — empty/truncated,
   previous backups that already failed.
3. Biggest quick win: `ai1wm-backups` (11 GB) — download the newest `.wpress` off-site,
   then delete the older ones. Old site copies (`respaldo-junio`, `respaldo_wp_mayo_2020`,
   `sitioold`, `back`, `plugins-back`, `mu-plugins-backup`) are secondary candidates.
4. Mailbox cleanup needs a client decision (archive, not blind-delete).
5. Check usage before/after any operation: `ssh circuito-lider 'quota -s'`.

## Safety Rules

1. This is a production hosting account; prefer read-only inspection first.
2. Database dumps and file deletions/overwrites require explicit user confirmation.
3. Do not touch `wp-config.php` (mode `777`) or `.htaccess` without a backup.
4. The SSH server rate-limits: after several rapid connections it returns `kex_exchange_identification: Connection reset by peer`. Wait ~20 s and retry; avoid opening many sessions in parallel.

## Security Status — RECOVERED (remediated 2026-09-30)

Full incident report: `~/Documents/Equilibrio/Circuito Lider/INFORME-INCIDENTE-2026-09-28.md`.

The site was compromised and has been cleaned. All IOCs were moved (not deleted) to
`~/quarantine-20260930-155927/` with `MANIFEST.txt` (sha256) and `ROLLBACK.sh`
(`bash ROLLBACK.sh --db` restores files + DB options). Cron backup: `~/crontab.bak`.

Removed (do NOT restore unless diagnosing):
- `public_html/data.php` — remote `eval` loader (R2 `haolt.txt`).
- `public_html/wp-content/class.php` — AES-256-CBC payload + `eval`.
- `public_html/cgi-bin/lind.php` — remote `eval` loader (GitHub `NoobTecho`, marker `#HSD___`).
- `public_html/wp-content/plugins/wp-engine-module/` — arbitrary file upload backdoor.
- `public_html/wp-content/ALFA_DATA/` — Perl CGI webshell (`system(decode_base64(cmd))`, marker "Coded By Sole Sad & Invisible").
- `wp-content/themes/astra-child/contact.php` — "PMTOTO" /\u{1F4B3} SEO-spam page.
- DB options `crp_redirect_settings`, `custom_redirect_install_date` (redirect to `scentx.org`).
- Cron line `#*/19 ... php -r 'eval(gzinflate(base64_decode(...)))'` — reinfector that injected `@eval($_SERVER['HTTP_3A59E12']);` into `wp-includes/meta.php` and preserved mtime.
- Empty artifacts: `mu-plugins/cache.php`, `plugins/seo-framework/`, `lider/include.php`, `app/inc.php`, `api/app.php`.

STILL PENDING (re-infection possible until done):
1. Unidentified SSH key `mega@DESKTOP-2OII6D4` in `~/.ssh/authorized_keys` — confirm owner before removing.
2. Rotate credentials: WP admins, MySQL `circuito_web_eq` (update `wp-config.php` AND the Laravel app together), cPanel/SSH, mail.
3. Verify WP users `Produccion` (soyzackdiaz@gmail.com) and `Locutor_bg` (Batita.gj@gmail.com) are legitimate.
4. `app.circuitolider.com` has no DNS A record (pre-existing).

Always re-scan before deploying — backdoors get re-dropped while access persists:

```bash
ssh circuito-lider 'grep -rIl --include=*.php -e "NoobTecho" -e "manz_bule" -e "#HSD" -e "alfacgiapi" -e "scentx" -e "xkya" ~/public_html 2>/dev/null; crontab -l'
ssh circuito-lider 'cd ~/public_html && wp core verify-checksums --allow-root'
```

`meta.php` will always report a checksum mismatch (2 blank lines) — benign residue, not malware.
