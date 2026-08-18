---
name: ispconfig-app02
description: SSH connection to ISPConfig server at 20.25.58.96. Use when the user needs to manage sites, databases, security, or remediate malware on ispconfig-app02 (Ubuntu, ISPConfig panel).
---

# ispconfig-app02 (ISPConfig)

## Connection

```
ssh ispconfig-app02
```

Alias configured in `~/.ssh/config` (Host ispconfig-app02 → 20.25.58.96, user `ispconfig-app02-user`, key `~/.ssh/ispconfig-app02-key.pem`).

## Server Details

- Hostname: polarappserver2
- OS: Ubuntu (ISPConfig panel)
- IP: 20.25.58.96 (public)
- Panel: ISPConfig
- Web: Apache2
- PHP: 8.1 (FPM)

## Key Paths

| Path | Purpose |
|---|---|
| /var/www/clients/client{N}/web{N}/web/ | Document roots |
| /etc/apache2/sites-enabled/ | Apache vhost configs |
| /etc/php/8.1/fpm/pool.d/ | PHP-FPM pool configs |
| /var/log/ispconfig/httpd/{domain}/ | Access/error logs |

## Known Sites

| Site | User | Client | Status |
|---|---|---|---|
| quaker.com.co | web105 | client18 | COMPROMETIDO |
| promocionespepsi.com | web70 | client16 | COMPROMETIDO |
| bodegaspomar.com.ve | web87 | client4 | Limpio |
| redactivateyconstruye.org | web90 | client1 | Limpio (wp-file-manager) |
| devcalendario.dogourmet.com | web111 | client5 | Limpio (wp-file-manager) |
| mundofelinopolar.com | web112 | client1 | Limpio |
| calendariodogourmet.com | web108 | client5 | Limpio |
| campamentopan.com | web66 | client12 | Limpio |
| unikatgatos.com | web115 | client1 | Limpio |
| panfoodbusiness.global | web71 | client12 | Limpio |
| golden.com.ve | — | — | Limpio |

## Malware Incident (August 2026)

**Compromised sites:**
- quaker.com.co (web105) - Active daemon PID 1128043 (`l.php`)
- promocionespepsi.com (web70) - Malicious files on disk

**Malware components:**
- `l.php` - Persistent daemon, restores `.htaccess` and `index.php` every 1 second
- `lock360.php` - RCE backdoor fetching from C2 (`c.zvo1.xyz`, `c2.icw7.com`)
- `.htaccess` - Blocks all PHP except malicious files
- `index.php` - SEO spam proxy sending to `us505-v352.usamazon24.click`

**C2 domains:**
- `c.zvo1.xyz`
- `c2.icw7.com`
- `us505-v352.usamazon24.click`

**Attacker IP:** `45.78.56.159`

## Common Tasks

- Check disk: `df -h`
- Restart web: `sudo systemctl reload apache2`
- PHP-FPM: `sudo systemctl restart php8.1-fpm`
- Check logs: `sudo tail -50 /var/log/ispconfig/httpd/{domain}/error.log`
- Find malware: `sudo find /var/www/clients -name '.htaccess' -exec grep -l 'lock360' {} \;`
- Kill suspicious process: `sudo ps aux | grep 'php.*/var/www' | grep -v php-fpm`

## Safety Rules

1. **Always verify before killing processes** - check PID is malware, not legitimate
2. **Backup before cleanup** - `tar czf /root/backup/pre-cleanup-$(date +%Y%m%d).tar.gz /path/to/site/`
3. **Preserve forensic evidence** - dump `/proc/{PID}/fd/` BEFORE killing processes
4. **Rotate credentials** after any compromise
5. **Check all vhosts** before declaring server clean
