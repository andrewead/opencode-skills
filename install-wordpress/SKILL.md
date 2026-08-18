---
name: install-wordpress
description: "Installs a standard WordPress site on an Equilibrio Webhosting (HestiaCP) virtualhost on an Azure VM. Prompts for domain, Hestia system user, database credentials, WordPress admin credentials, and ACL user. Downloads WordPress, creates wp-config.php, runs wp core install, sets directory permissions via ACLs, and updates siteurl/home to HTTPS. USE FOR: install WordPress, nuevo WordPress, crear sitio WordPress, WordPress en Hestia, WordPress en Equilibrio, deploy WordPress, WordPress site setup DO NOT USE FOR: Bedrock installations, Laravel projects, WordPress multisite, existing WordPress migrations, theme/plugin development."
license: MIT
metadata:
  author: Equilibrio Agency
  version: "1.0.0"
---

# Install WordPress Skill

Instala WordPress estándar en un virtualhost de HestiaCP sobre una VM de Azure (Equilibrio Webhosting), solicitando todas las credenciales necesarias al usuario y configurando permisos ACL.

## Pre-Execution Requirements

> **MANDATORY:** Before executing, verify you are logged into Azure CLI (`az account show`) and can access the target VM via `az vm run-command invoke`.

## Workflow

### Step 1: Gather Inputs from the User

Ask the user for each of the following fields. Present them as a form and get confirmation before proceeding.

| # | Field | Example | Notes |
|---|-------|---------|-------|
| 1 | **Domain / VirtualHost** | `midominio.equilibrio.dev` | Full domain name, sans protocol |
| 2 | **Hestia System User** | `cliente_user` | Must exist in `/home/` on the VM |
| 3 | **Database Name** | `cliente_user_db_web_dev` | Should exist in MySQL |
| 4 | **Database User** | `cliente_user_db_user_dev` | Must have access to the DB |
| 5 | **Database Password** | `password123` | Can contain special chars |
| 6 | **Database Host** | `localhost` | Usually `localhost` |
| 7 | **WP Admin Username** | `admin` | WordPress admin login |
| 8 | **WP Admin Password** | `securePass123` | WordPress admin password |
| 9 | **WP Admin Email** | `admin@example.com` | WordPress admin email |
| 10 | **ACL User** | `cliente_user` | Hestia user or staff user who needs file access |

### Step 2: Verify Prerequisites on the VM

Run the following checks using `az vm run-command invoke`:

```bash
az vm run-command invoke \
  --resource-group RG-EQUILIBRIO-WEBHOSTING \
  --name vm-equilibrrio-webhosting \
  --command-id RunShellScript \
  --scripts "echo '--- USER ---'; id <HESTIA_USER> 2>&1; echo '--- FOLDER ---'; ls -d /home/<HESTIA_USER>/web/<DOMAIN>/public_html 2>&1; echo '--- DB ---'; mysql -u <DB_USER> -p'<DB_PASS>' -h <DB_HOST> -e 'SHOW DATABASES LIKE \"<DB_NAME>\";' 2>&1; echo '--- WP-CLI ---'; which wp 2>&1"
```

If any check fails, report the error to the user and stop (unless it's a minor issue like `public_html` missing; you can create it with `mkdir -p`).

### Step 3: Install WordPress

Use a **temporary script file** on the VM to avoid shell escaping issues with special characters in passwords. The script should not be echoed back to the user securely.

Construct and invoke:

```bash
az vm run-command invoke \
  --resource-group RG-EQUILIBRIO-WEBHOSTING \
  --name vm-equilibrrio-webhosting \
  --command-id RunShellScript \
  --scripts "cat << 'SCRIPTEOF' > /tmp/wp_install_<RANDOM>.sh
#!/bin/bash
set -e
cd /home/<HESTIA_USER>/web/<DOMAIN>/public_html

wget -q https://wordpress.org/latest.tar.gz
tar -xzf latest.tar.gz --strip-components=1
rm latest.tar.gz

/usr/local/bin/wp config create \
  --dbname='<DB_NAME>' \
  --dbuser='<DB_USER>' \
  --dbpass='<DB_PASS>' \
  --dbhost='<DB_HOST>' \
  --allow-root

/usr/local/bin/wp core install \
  --url='https://<DOMAIN>' \
  --title='<SITE_TITLE>' \
  --admin_user='<WP_ADMIN_USER>' \
  --admin_password='<WP_ADMIN_PASS>' \
  --admin_email='<WP_ADMIN_EMAIL>' \
  --allow-root

# Fix siteurl and home to HTTPS (if not already)
/usr/local/bin/wp option update siteurl 'https://<DOMAIN>' --allow-root
/usr/local/bin/wp option update home 'https://<DOMAIN>' --allow-root

# Set ACLs so the designated user can manage files
setfacl -R -m u:<ACL_USER>:rwx /home/<HESTIA_USER>/web/<DOMAIN>/public_html
setfacl -R -d -m u:<ACL_USER>:rwx /home/<HESTIA_USER>/web/<DOMAIN>/public_html

echo 'INSTALLATION_COMPLETE'
SCRIPTEOF
chmod +x /tmp/wp_install_<RANDOM>.sh && bash /tmp/wp_install_<RANDOM>.sh && rm /tmp/wp_install_<RANDOM>.sh"
```

**Important:** Replace `<RANDOM>` with a short random string (e.g., `date +%s` is not reliable across `run-command`, use `$RANDOM` if available in the shell or a static pre-defined suffix like the user name).

### Step 4: Verify the Installation

Confirm everything is in place:

```bash
az vm run-command invoke \
  --resource-group RG-EQUILIBRIO-WEBHOSTING \
  --name vm-equilibrrio-webhosting \
  --command-id RunShellScript \
  --scripts "cd /home/<HESTIA_USER>/web/<DOMAIN>/public_html && /usr/local/bin/wp core is-installed --allow-root && /usr/local/bin/wp user list --allow-root && echo '--- ACL ---' && getfacl /home/<HESTIA_USER>/web/<DOMAIN>/public_html | head -n 10"
```

### Step 5: Report Results to User

Present the final summary:

| Item | Value |
|------|-------|
| **Site URL** | `https://<DOMAIN>` |
| **WP Admin** | `<WP_ADMIN_USER>` |
| **Login Page** | `https://<DOMAIN>/wp-admin` |
| **Document Root** | `/home/<HESTIA_USER>/web/<DOMAIN>/public_html` |

> **Note:** Do **not** repeat the passwords back to the user in plain text unless they explicitly ask.

## Troubleshooting

| Symptom | Likely Cause | Fix |
|---------|-------------|-----|
| `Access denied for user` when checking DB | Wrong password or user doesn't exist in MySQL | Ask user to verify credentials in HestiaCP |
| `No such file or directory` for public_html | Domain not created in Hestia yet | Ask user to add the domain via HestiaCP first |
| `wp: command not found` | WP-CLI not installed on VM | This should not happen; escalate |
| `Mixed Content` error after install | `siteurl`/`home` still on HTTP | Always set them to HTTPS in Step 3 |
| `Database connection error` during wp core install | DB credentials wrong or host not `localhost` | Double-check DB_USER, DB_PASS, DB_HOST |
| ACL not working | ACL not applied to new files | Always add the default ACL (`-d`) flag |
