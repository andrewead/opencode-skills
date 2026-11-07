#!/bin/bash
# vpn-connect.sh - Conectar VPN Genven con split tunneling (Linux/Mac)

set -e

VPN_NAME="Premios Genven"
SERVER_IP="10.11.2.4"
OS="$(uname -s)"

case "$OS" in
    Linux)
        if ! command -v nmcli &>/dev/null; then
            echo "❌ NetworkManager no disponible"
            exit 1
        fi

        if ! nmcli connection show "$VPN_NAME" &>/dev/null; then
            echo "❌ Conexión VPN '$VPN_NAME' no encontrada"
            echo "Configurar la VPN manualmente primero"
            exit 1
        fi

        nmcli connection modify "$VPN_NAME" ipv4.never-default yes 2>/dev/null
        nmcli connection modify "$VPN_NAME" +ipv4.routes "$SERVER_IP/32" 2>/dev/null

        nmcli connection up "$VPN_NAME"
        echo "✅ VPN conectada con split tunneling"
        ;;

    Darwin)
        echo "⚠️  En macOS, conectar la VPN manualmente desde FortiClient"
        echo "Una vez conectada, ejecuta: $0 verify"
        ;;

    *)
        echo "❌ OS no soportado: $OS"
        exit 1
        ;;
esac

sleep 2
"$SCRIPT_DIR/vpn-status.sh" 2>/dev/null || true
