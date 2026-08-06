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
| /dev/sda1 (/) | 30 GB | OS + sites (~78%) |
| /dev/sdc1 (/var/www) | 63 GB | Data disk (~1%) |

## Key Paths

| Path | Purpose |
|---|---|
| /home/{user}/web/{domain}/public_html | Document roots |
| /home/{user}/conf/web/{domain}/ | Nginx/Apache configs |
| /backup | symlink to /var/www/backups |
| /opt/nodejs/bin/node | Node.js v24.16.0 (global) |
| /opt/equilibrio-mu-block-users.php | MU-plugin for REST API hardening |
| /var/log/apache2/domains/ | Access and error logs |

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
