---
name: premios-genven-ssh
description: "SSH connection to Premios Genven staging server (10.11.2.4) via VPN split tunneling. Auto-configures VPN on Linux (NetworkManager) or macOS (FortiClient CLI). Manages LAMP + Sage/Roots stack. USE FOR: connect premios genven, ssh staging, manage premios server, deploy sage, configure lamp, install bedrock, setup https. DO NOT USE FOR: production server (use equilibrio-webhosting), other VPNs (use eanx-azure-investigar)."
---

# premios-genven-ssh

## Overview

Servidor staging de Premios Genven en Azure (AZSRVPREMIOSGVDEV). Stack LAMP con Sage/Roots para WordPress. Solo accesible via VPN con split tunneling.

---

## Server Details

| Property | Value |
|----------|-------|
| Hostname | AZSRVPREMIOSGVDEV |
| Private IP | 10.11.2.4 |
| OS | Ubuntu 24.04.4 LTS (Azure VM) |
| RAM | 7.7 GB |
| Disk | 29 GB |
| CPUs | 2 |

| Credential | Value |
|------------|-------|
| SSH User | equilibrio |
| SSH Pass | #Eqbrt0958.01* |
| FTP User | ftp_premiosgenven_user |
| FTP Pass | Genven2026! |
| DB Name | premios_genven |
| DB User | premios_user |
| DB Pass | Genven2026! |

---

## Quick Start

```bash
# Conectar VPN + SSH en un solo paso
./scripts/ssh-connect.sh

# Ejecutar comando remoto
./scripts/ssh-connect.sh "sudo systemctl status apache2"

# Ver estado del servidor
./scripts/server-status.sh
```

---

## Scripts Reference

| Script | Purpose |
|--------|---------|
| `vpn-connect.sh` | Conectar VPN con split tunneling |
| `vpn-disconnect.sh` | Desconectar VPN |
| `vpn-status.sh` | Ver estado de VPN y rutas |
| `ssh-connect.sh` | Conectar SSH (auto-conecta VPN) |
| `server-status.sh` | Verificar estado del stack LAMP |
| `install-bedrock-sage.sh` | Instalar Bedrock + Sage |
| `setup-https.sh` | Configurar HTTPS con Let's Encrypt |

---

## VPN Connection

### Linux (NetworkManager)

```bash
# Conectar VPN
nmcli connection up "Premios Genven"

# Configurar split tunneling (solo si no esta configurado)
nmcli connection modify "Premios Genven" ipv4.never-default yes
nmcli connection modify "Premios Genven" +ipv4.routes "10.11.2.4/32"

# Desconectar VPN
nmcli connection down "Premios Genven"
```

### macOS

Conectar manualmente desde FortiClient. El servidor solo es accesible via VPN.

---

## SSH Connection

```bash
# Usando sshpass
sshpass -p '#Eqbrt0958.01*' ssh -o StrictHostKeyChecking=no -o PreferredAuthentications=password -o PubkeyAuthentication=no equilibrio@10.11.2.4

# Usando script (recomendado)
./scripts/ssh-connect.sh
./scripts/ssh-connect.sh "comando a ejecutar"
```

---

## Stack Overview

| Service | Version | Status |
|---------|---------|--------|
| Apache2 | 2.4.58 | active |
| MariaDB | 10.11.14 | active |
| PHP | 8.2.33 | active |
| Composer | 2.10.3 | installed |
| Node.js | 20.20.2 | installed |
| npm | 10.8.2 | installed |
| VSFTPD | 3.0.5 | active |

---

## Key Paths

| Path | Purpose |
|------|---------|
| /var/www/premios.genven.com | Project root |
| /var/www/premios.genven.com/web | Apache DocumentRoot |
| /etc/apache2/sites-available/premios.genven.com.conf | Apache vhost |
| /etc/vsftpd.conf | FTP config |
| /etc/mysql/ | MariaDB config |

---

## Common Tasks

### Service Management

```bash
./scripts/ssh-connect.sh "sudo systemctl status apache2"
./scripts/ssh-connect.sh "sudo systemctl restart apache2"
./scripts/ssh-connect.sh "sudo systemctl status mariadb"
./scripts/ssh-connect.sh "sudo systemctl restart mariadb"
./scripts/ssh-connect.sh "sudo systemctl status vsftpd"
./scripts/ssh-connect.sh "sudo systemctl restart vsftpd"
```

### Logs

```bash
./scripts/ssh-connect.sh "sudo tail -50 /var/log/apache2/premios-error.log"
./scripts/ssh-connect.sh "sudo tail -50 /var/log/apache2/premios-access.log"
./scripts/ssh-connect.sh "sudo tail -50 /var/log/mysql/error.log"
```

### Composer

```bash
./scripts/ssh-connect.sh "cd /var/www/premios.genven.com && composer install"
./scripts/ssh-connect.sh "cd /var/www/premios.genven.com && composer update"
./scripts/ssh-connect.sh "cd /var/www/premios.genven.com && composer dump-autoload"
```

### Node.js

```bash
./scripts/ssh-connect.sh "cd /var/www/premios.genven.com && npm install"
./scripts/ssh-connect.sh "cd /var/www/premios.genven.com && npm run build"
./scripts/ssh-connect.sh "cd /var/www/premios.genven.com && npm run dev"
```

### Database

```bash
./scripts/ssh-connect.sh "sudo mysql -e 'SHOW DATABASES;'"
./scripts/ssh-connect.sh "sudo mysql -e 'SHOW PROCESSLIST;'"
./scripts/ssh-connect.sh "sudo mysql -e \"CREATE DATABASE IF NOT EXISTS premios_genven;\""
./scripts/ssh-connect.sh "sudo mysql -e \"CREATE USER IF NOT EXISTS 'premios_user'@'localhost' IDENTIFIED BY 'Genven2026!'; GRANT ALL PRIVILEGES ON premios_genven.* TO 'premios_user'@'localhost'; FLUSH PRIVILEGES;\""
```

### Permissions

```bash
./scripts/ssh-connect.sh "sudo chown -R ftp_premiosgenven_user:www-data /var/www/premios.genven.com"
./scripts/ssh-connect.sh "sudo find /var/www/premios.genven.com -type d -exec chmod 775 {} \;"
./scripts/ssh-connect.sh "sudo find /var/www/premios.genven.com -type f -exec chmod 664 {} \;"
```

---

## Safety Rules

1. **VPN requerida** - El servidor solo es accesible via VPN Genven
2. **Credenciales hardcodeadas** - No exponer en logs o mensajes
3. **Confirmar mutaciones** - Preguntar antes de reiniciar servicios
4. **Verificar despues de cambios** - Comprobar que servicios siguen activos
5. **Backup antes de cambios criticos** - Respaldar configuraciones
