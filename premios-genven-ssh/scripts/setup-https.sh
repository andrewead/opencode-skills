#!/bin/bash
# setup-https.sh - Configurar HTTPS con Let's Encrypt

set -e

DOMAIN="premios.genven.com"
EMAIL="admin@genven.com"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Configurando HTTPS para $DOMAIN ==="

echo "1. Instalando Certbot..."
"$SCRIPT_DIR/ssh-connect.sh" "sudo apt install -y certbot python3-certbot-apache"

echo "2. Obteniendo certificado..."
"$SCRIPT_DIR/ssh-connect.sh" "sudo certbot --apache -d $DOMAIN --non-interactive --agree-tos --email $EMAIL"

echo "3. Verificando renovacion..."
"$SCRIPT_DIR/ssh-connect.sh" "sudo certbot renew --dry-run"

echo ""
echo "✅ HTTPS configurado para $DOMAIN"
echo "Certificado se renueva automaticamente"
