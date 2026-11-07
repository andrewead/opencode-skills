---
name: sdx1-proxy-ssh
description: SSH connection to the SDX1 nginx proxy VM (vm-sdx1-proxy, Pluxee/Sodexo) at 20.65.81.53 (Azure, Ubuntu 22.04, nginx). Use when the user needs to connect to, inspect, or diagnose the nginx reverse proxy in front of sdx1. PRODUCTION — do NOT use for sdx1 itself (use sdx1-ssh).
---

# sdx1-proxy-ssh (Pluxee/Sodexo — PRODUCTION)

> This is the production nginx origin for `sodexo-mexico.equilibrio.mobi`.
> Any mutating action requires explicit confirmation.

## Connection

```bash
ssh -i ~/.ssh/id_rsa \
    -o IdentitiesOnly=yes \
    -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null \
    azureuser@20.65.81.53
```

Recommended alias (not configured yet):

```
Host sdx1-proxy
    HostName 20.65.81.53
    User azureuser
    IdentityFile ~/.ssh/id_rsa
    IdentitiesOnly yes
    ConnectTimeout 15
```

## Properties

| Property | Value |
|---|---|
| Hostname | vm-sdx1-proxy |
| Public IP | 20.65.81.53 |
| Private IP | 192.168.5.6 |
| User | azureuser (sudo NOPASSWD) |
| SSH Key | ~/.ssh/id_rsa |
| Resource Group | SDX1 |
| Location | eastus2 |
| Size | Standard_B2s |
| OS | Ubuntu 22.04.5 LTS |
| NGINX | 1.18.0 |
| NSG | nsg-vm-sdx1-proxy |
| Subscription | Equilibrio Agencia Digital (9aaf3019-6817-458a-9322-42cb21e97c27) |

## Role

Entry point of `sodexo-mexico.equilibrio.mobi` behind Cloudflare.

| Path | Upstream |
|---|---|
| `/oneappback` | `http://192.168.5.4:80` (sdx1 Apache) |
| `/` | `http://192.168.5.4:3002` (sodexo-app-1, Feathers/Express) |

- Vhost: `/etc/nginx/sites-enabled/sdx1-proxy`
- Certificate: `/etc/letsencrypt/live/sodexo-mexico.equilibrio.mobi/`
  (**expired 2026-09-03**; Cloudflare currently tolerates it in Full mode)
- Datadog agent running
- No global IPv6; `ufw` inactive

## Verify connection

```bash
hostname && sudo -n true && echo SUDO_OK
systemctl is-active nginx && sudo -n nginx -t
sudo -n ss -ltnp | grep -E ':80|:443'
```

## Useful read-only diagnostics

```bash
sudo -n nginx -T | grep -E "server_name|listen |proxy_pass|ssl_certificate "
sudo -n certbot certificates
sudo -n tail -50 /var/log/nginx/error.log
```

## Gotchas

- The correct key is `~/.ssh/id_rsa`. **`~/.ssh/sdx1_proxy_key` does NOT work.**
- NSG `nsg-vm-sdx1-proxy` allows SSH only from `179.1.233.37` and
  `206.62.141.144`. Our egress towards this host is `179.1.233.37`.
- The vhost is catch-all (`server_name *.equilibrio.mobi`), which is why it also
  answers on the raw IP.
- `access_log off` in the vhost; use `error.log` for diagnostics.

## Azure fallback (no SSH)

```bash
az vm show -g SDX1 -n vm-sdx1-proxy -d -o table
az network nsg rule list -g SDX1 --nsg-name nsg-vm-sdx1-proxy -o table
```

## Not in scope

Cloudflare configuration, certificates and the application running on sdx1.
For sdx1 use the `sdx1-ssh` skill.
