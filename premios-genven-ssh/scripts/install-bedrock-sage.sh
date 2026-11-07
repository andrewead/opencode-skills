#!/bin/bash
# install-bedrock-sage.sh - Instalar Bedrock + Sage en el servidor

set -e

PROJECT_DIR="/var/www/premios.genven.com"
DB_NAME="premios_genven"
DB_USER="premios_user"
DB_PASS="Genven2026!"
SITE_URL="http://premios.genven.com"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Instalando Bedrock + Sage ==="

echo "1. Creando base de datos..."
"$SCRIPT_DIR/ssh-connect.sh" "sudo mysql -e \"CREATE DATABASE IF NOT EXISTS $DB_NAME;\""
"$SCRIPT_DIR/ssh-connect.sh" "sudo mysql -e \"CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS'; GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost'; FLUSH PRIVILEGES;\""

echo "2. Instalando Bedrock..."
"$SCRIPT_DIR/ssh-connect.sh" "cd $PROJECT_DIR && composer create-project roots/bedrock ."

echo "3. Configurando wp-config..."
"$SCRIPT_DIR/ssh-connect.sh" "cd $PROJECT_DIR && sed -i 's/database_name/$DB_NAME/g' config/application.php"
"$SCRIPT_DIR/ssh-connect.sh" "cd $PROJECT_DIR && sed -i 's/database_user/$DB_USER/g' config/application.php"
"$SCRIPT_DIR/ssh-connect.sh" "cd $PROJECT_DIR && sed -i 's/database_password/$DB_PASS/g' config/application.php"
"$SCRIPT_DIR/ssh-connect.sh" "cd $PROJECT_DIR && sed -i 's|http://example.com|$SITE_URL|g' config/application.php"

echo "4. Instalando Sage..."
"$SCRIPT_DIR/ssh-connect.sh" "cd $PROJECT_DIR/web/app/themes && composer create-project roots/sage sage"

echo "5. Configurando permisos..."
"$SCRIPT_DIR/ssh-connect.sh" "sudo chown -R ftp_premiosgenven_user:www-data $PROJECT_DIR"
"$SCRIPT_DIR/ssh-connect.sh" "sudo find $PROJECT_DIR -type d -exec chmod 775 {} \;"
"$SCRIPT_DIR/ssh-connect.sh" "sudo find $PROJECT_DIR -type f -exec chmod 664 {} \;"

echo ""
echo "✅ Bedrock + Sage instalados"
echo "Acceder a $SITE_URL para completar la configuracion de WordPress"
