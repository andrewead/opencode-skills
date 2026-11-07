#!/bin/bash
# vpn-status.sh - Ver estado de la VPN Genven

set -e

VPN_NAME="Premios Genven"
SERVER_IP="10.11.2.4"
OS="$(uname -s)"

echo "=== Estado VPN ==="
case "$OS" in
    Linux)
        if command -v nmcli &>/dev/null; then
            if nmcli connection show --active | grep -q "$VPN_NAME"; then
                echo "✅ VPN activa: $VPN_NAME"
            else
                echo "❌ VPN no activa"
            fi
        fi
        ;;
    Darwin)
        echo "Verificar en FortiClient o preferencias de red"
        ;;
esac

echo ""
echo "=== Ruta a servidor ==="
if command -v ip &>/dev/null; then
    ip route get $SERVER_IP 2>/dev/null || echo "❌ Sin ruta a $SERVER_IP"
elif command -v route &>/dev/null; then
    route get $SERVER_IP 2>/dev/null || echo "❌ Sin ruta a $SERVER_IP"
fi

echo ""
echo "=== Conectividad Internet ==="
if ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
    echo "✅ Internet funcionando"
else
    echo "❌ Sin conectividad a internet"
fi
