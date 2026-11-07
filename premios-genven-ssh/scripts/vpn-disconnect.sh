#!/bin/bash
# vpn-disconnect.sh - Desconectar VPN Genven

set -e

VPN_NAME="Premios Genven"
OS="$(uname -s)"

case "$OS" in
    Linux)
        if nmcli connection show --active | grep -q "$VPN_NAME"; then
            nmcli connection down "$VPN_NAME"
            echo "✅ VPN desconectada"
        else
            echo "⚠️  VPN no estaba activa"
        fi
        ;;
    Darwin)
        echo "⚠️  Desconectar VPN manualmente desde FortiClient"
        ;;
esac
