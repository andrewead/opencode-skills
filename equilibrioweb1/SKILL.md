---
name: equilibrioweb1
description: SSH connection to the legacy ISPConfig server at 104.210.3.155. Use when the user needs to access the original production sites (beyond.winexco.com) before they were migrated to HestiaCP.
---

# equilibrioweb1 (ISPConfig)

## Connection

```
ssh equilibrioweb1
```

## Server Details

- Hostname: equilibrioweb1
- OS: Ubuntu 18.04 (Azure)
- Panel: ISPConfig
- PHP: 7.4 (primary)
- Web: Apache2 only

## Disk Layout

| Mount | Size | Usage |
|---|---|---|
| /dev/sdb1 (/data) | 16 GB | All sites + data (~80%) |

## Key Paths

| Path | Purpose |
|---|---|
| /data/www/clients/ | ISPConfig client directories |
| /data/www/clients/client7/web262/web/ | beyond.winexco.com (WinexCo Laravel + Orchid) |
| /data/www/clients/client1/web311/web/ | beyond.equilibrio.dev (old dev) |
| /etc/letsencrypt/live/ | SSL certificates |

## Key Notes

- Sites use Apache with PHP-FPM 7.4 sockets (`/var/lib/php7.4-fpm/`)
- SSL: Let's Encrypt via certbot
- Mail: Postfix/Dovecot
- MySQL/MariaDB: databases prefixed by ISPConfig client ID (e.g., `c7_winexco`)
