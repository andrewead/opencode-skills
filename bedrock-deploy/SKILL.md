---
name: bedrock-deploy
description: Deploy WordPress sites using Bedrock + Sage + Azure Blob Storage on HestiaCP. Use ONLY when the user explicitly asks to deploy WordPress + Sage, Bedrock + Sage, or Roots stack with Azure uploads. Do NOT activate for generic WordPress deploys, plain site deployments, or non-Sage themes.
---

# Bedrock + Sage + Azure Blob Storage Deployment

This skill guides the deployment of WordPress sites using the Roots stack (Bedrock + Sage) with Azure Blob Storage for uploads via Blobfuse2 on HestiaCP servers.

## Variables to Collect from User

Before starting, ask the user for:

| Variable | Example | Description |
|---|---|---|
| `dominio` | `affre-dev.equilibrio.dev` | Full domain name |
| `user` | `brandcrops_user` | HestiaCP system user |
| `branch` | `dev` | Git branch to deploy |
| `repo` | `git@github.com:EQUILIBRIO/affre-web.git` | Git repository URL |
| `nombre-tema` | `affre-theme` | Sage theme directory name |
| `php-version` | `8.3` | PHP-FPM version |
| `azure-account` | `staequilibrioweb376` | Azure Storage Account name |
| `azure-container` | `uploads` | Azure Blob container |
| `db-name` | `brandcrops_user_affre-dev-db` | Database name |
| `db-user` | `brandcrops_user_affre-dev` | Database user |
| `db-password` | *(generated)* | Database password |

## SSH Access

```bash
ssh -i ~/.ssh/equilibrio-webhosting-key.pem equilibrio-webhosting-user@74.249.148.208
```

## Deployment Steps

### Paso 1: Despliegue del Código

1. Limpiar directorio:
```bash
sudo -u <user> rm -f /home/<user>/web/<dominio>/public_html/{index.html,robots.txt}
```

2. Clonar repositorio:
```bash
sudo -u <user> git clone -b <branch> <repo> /home/<user>/web/<dominio>/public_html/
```

### Paso 2: Configuración de Bedrock (.env)

1. Crear `.env` desde `.env.example`:
```bash
cd /home/<user>/web/<dominio>/public_html/
sudo -u <user> cp .env.example .env
```

2. Editar variables críticas:
```ini
DB_NAME="<db-name>"
DB_USER="<db-user>"
DB_PASSWORD="<db-password>"
WP_HOME="https://<dominio>"
WP_SITEURL="https://<dominio>/wp"
WP_ENV="production"
```

3. Generar salts únicos:
```bash
curl -s https://api.wordpress.org/secret-key/1.1/salt/ >> .env
```

### Paso 3: Instalación de Dependencias

**A. Dependencias de PHP (Root):**
```bash
cd /home/<user>/web/<dominio>/public_html/
sudo -u <user> composer install
```

**B. Dependencias del Tema (Sage):**
```bash
cd /home/<user>/web/<dominio>/public_html/web/app/themes/<nombre-tema>/
sudo -u <user> composer install
sudo -u <user> npm install
sudo -u <user> npm run build
```

### Paso 4: Integración con Azure Blob Storage (Blobfuse2)

1. **Crear estructura en blob storage:**
```bash
sudo mkdir -p /mnt/blob-proyectos/uploads/<user>/<dominio>
sudo chown <user>:<user> /mnt/blob-proyectos/uploads/<user>/<dominio>
```

2. **Crear Symlink en Bedrock:**
```bash
cd /home/<user>/web/<dominio>/public_html/web/app
sudo -u <user> rm -rf uploads
sudo -u <user> ln -s /mnt/blob-proyectos/uploads/<user>/<dominio> uploads
```

3. **Ajustar Permisos:**
```bash
sudo chown -R <user>:<user> /mnt/blob-proyectos/uploads/<user>/<dominio>
```

### ️ Paso 4.5: Configurar PHP-FPM (CRÍTICO)

> **Sin este paso, WordPress NO podrá subir imágenes.** El `open_basedir` de PHP-FPM bloquea el acceso al symlink de Azure.

1. **Agregar `:/mnt/blob-proyectos` al `open_basedir`:**
```bash
sudo sed -i 's|php_admin_value\[open_basedir\] = \(.*\)|php_admin_value[open_basedir] = \1:/mnt/blob-proyectos|' /etc/php/<php-version>/fpm/pool.d/<dominio>.conf
```

2. **Aumentar memoria para procesamiento de imágenes:**
```bash
sudo bash -c 'echo "php_admin_value[memory_limit] = 512M" >> /etc/php/<php-version>/fpm/pool.d/<dominio>.conf'
```

3. **Recargar PHP-FPM:**
```bash
sudo systemctl reload php<php-version>-fpm
```

4. **Verificar que PHP puede escribir en uploads:**
```bash
sudo -u <user> bash -c 'touch /home/<user>/web/<dominio>/public_html/web/app/uploads/test_write && echo OK && rm /home/<user>/web/<dominio>/public_html/web/app/uploads/test_write'
```

### Paso 5: Configuración del Servidor Web (HestiaCP)

**A. Apache (Backend)**

Actualizar `apache2.conf` y `apache2.ssl.conf`:
```bash
sudo sed -i 's|DocumentRoot /home/<user>/web/<dominio>/public_html$|DocumentRoot /home/<user>/web/<dominio>/public_html/web|' /home/<user>/conf/web/<dominio>/apache2.conf
sudo sed -i 's|DocumentRoot /home/<user>/web/<dominio>/public_html$|DocumentRoot /home/<user>/web/<dominio>/public_html/web|' /home/<user>/conf/web/<dominio>/apache2.ssl.conf
```

**B. Nginx (Frontend Proxy)**

1. Actualizar root de estáticos:
```bash
sudo sed -i 's|root /home/<user>/web/<dominio>/public_html;|root /home/<user>/web/<dominio>/public_html/web;|' /etc/nginx/conf.d/domains/<dominio>.ssl.conf
```

2. Permitir Symlinks (agregar después del root):
```bash
sudo sed -i '/root \/home\/<user>\/web\/<dominio>\/public_html\/web;/a \    disable_symlinks off;' /etc/nginx/conf.d/domains/<dominio>.ssl.conf
```

3. Agregar mapeo de rutas Bedrock (antes del cierre del server block):
```nginx
location ^~ /wp-content/ {
    root /home/<user>/web/<dominio>/public_html/web;
    rewrite ^/wp-content/(.*)$ /app/$1 last;
}
```

4. Recargar servicios:
```bash
sudo systemctl reload nginx && sudo systemctl reload apache2
```

### Paso 6: Instalación de WordPress via WP-CLI

```bash
sudo -u <user> wp core install \
  --path=/home/<user>/web/<dominio>/public_html/web/wp \
  --url="https://<dominio>" \
  --title="Nombre del Sitio" \
  --admin_user="usuario" \
  --admin_password="password" \
  --admin_email="email@<dominio>" \
  --skip-email
```

Activar el tema:
```bash
sudo -u <user> wp theme activate <nombre-tema> --path=/home/<user>/web/<dominio>/public_html/web/wp
```

## Post-Deployment Verification Checklist

Execute these checks after deployment:

```bash
# 1. HTTP 200 on front page
curl -sI https://<dominio> | head -1
# Expected: HTTP/2 200

# 2. Upload directory writable
sudo -u <user> bash -c 'touch /home/<user>/web/<dominio>/public_html/web/app/uploads/test_write && echo OK && rm /home/<user>/web/<dominio>/public_html/web/app/uploads/test_write'
# Expected: OK

# 3. Theme active
sudo -u <user> wp theme is-active <nombre-tema> --path=/home/<user>/web/<dominio>/public_html/web/wp
# Expected: Success: '<nombre-tema>' is active.

# 4. Blobfuse2 mount active
mount | grep blobfuse
# Expected: blobfuse2 on /mnt/blob-proyectos/uploads type fuse

# 5. Symlink exists
ls -la /home/<user>/web/<dominio>/public_html/web/app/uploads
# Expected: uploads -> /mnt/blob-proyectos/uploads/<user>/<dominio>

# 6. Test image upload
sudo -u <user> bash -c 'php -r "$img = imagecreatetruecolor(100, 100); $white = imagecolorallocate($img, 255, 255, 255); imagefill($img, 0, 0, $white); imagepng($img, \"/tmp/test-upload.png\"); imagedestroy($img);"'
sudo -u <user> wp media import /tmp/test-upload.png --path=/home/<user>/web/<dominio>/public_html/web/wp
# Expected: Imported file '/tmp/test-upload.png' as attachment ID X.
rm /tmp/test-upload.png
```

## Troubleshooting

| Problem | Solution |
|---|---|
| Error 404 en imágenes | Verificar que `disable_symlinks off;` esté en Nginx y que el mount de Blobfuse2 esté activo. |
| Error 403 en FTP | El FTP de HestiaCP no sigue symlinks. Usar SFTP o SCP para subir archivos directamente al blob storage. |
| Error 500 / "Primary script unknown" | Verificar que el DocumentRoot de Apache apunte a `.../public_html/web` y no a `public_html`. |
| Error al subir imágenes / "server cannot process" | Verificar que `open_basedir` en PHP-FPM incluya `:/mnt/blob-proyectos`. Sin esto, PHP no puede acceder al symlink de Azure. También revisar `memory_limit >= 512M`. |
| Sincronización de archivos | Los archivos subidos via SFTP al symlink se sincronizan instantáneamente con Azure. |

## Key File Paths

| File | Purpose |
|---|---|
| `/home/<user>/web/<dominio>/public_html/.env` | Bedrock environment config |
| `/etc/nginx/conf.d/domains/<dominio>.ssl.conf` | Nginx SSL config |
| `/home/<user>/conf/web/<dominio>/apache2.ssl.conf` | Apache SSL config |
| `/etc/php/<php-version>/fpm/pool.d/<dominio>.conf` | PHP-FPM pool config |
| `/etc/blobfuse2/<dominio>.yaml` | Blobfuse2 mount config |
| `/etc/fstab` | Persistent mount entries |

## Notes

- **FTP Limitation:** HestiaCP FTP jail cannot follow symlinks. Use SCP as `equilibrio-webhosting-user` for file uploads.
- **Blobfuse2 Auth:** Uses Managed Identity (MSI) — no credentials in config files.
- **Theme Build:** Sage themes require `npm run build` to compile assets before activation.
