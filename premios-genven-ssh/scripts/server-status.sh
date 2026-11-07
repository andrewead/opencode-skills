#!/bin/bash
# server-status.sh - Verificar estado del stack LAMP en el servidor

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

"$SCRIPT_DIR/ssh-connect.sh" "echo '--- Sistema ---' && uname -n && echo '' && echo '--- Servicios ---' && printf 'Apache2:  %s\n' \$(systemctl is-active apache2) && printf 'MariaDB:  %s\n' \$(systemctl is-active mariadb) && printf 'VSFTPD:   %s\n' \$(systemctl is-active vsftpd) && echo '' && echo '--- Versiones ---' && php -v | head -1 && composer --version 2>/dev/null || echo 'Composer: no instalado' && node -v 2>/dev/null || echo 'Node.js: no instalado' && npm -v 2>/dev/null || echo 'npm: no instalado' && echo '' && echo '--- Recursos ---' && df -h / | tail -1 && free -h | grep Mem && echo '' && echo '--- Puertos ---' && ss -tlnp | grep -E ':80|:22|:21|:3306' | head -10"
