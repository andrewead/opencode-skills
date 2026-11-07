#!/bin/bash
# ssh-connect.sh - Conectar SSH al servidor Premios Genven

set -e

SERVER_IP="10.11.2.4"
SSH_USER="equilibrio"
SSH_PASS='#Eqbrt0958.01*'
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v sshpass &>/dev/null; then
    echo "❌ sshpass no instalado"
    echo "Instalar con: sudo apt install sshpass"
    exit 1
fi

if ! ip route get $SERVER_IP &>/dev/null && ! route get $SERVER_IP &>/dev/null; then
    echo "⚠️  VPN no conectada. Conectando..."
    "$SCRIPT_DIR/vpn-connect.sh"
fi

if [ -n "$1" ]; then
    sshpass -p "$SSH_PASS" ssh -o StrictHostKeyChecking=no -o PreferredAuthentications=password -o PubkeyAuthentication=no -o ConnectTimeout=15 "$SSH_USER@$SERVER_IP" "$@"
else
    sshpass -p "$SSH_PASS" ssh -o StrictHostKeyChecking=no -o PreferredAuthentications=password -o PubkeyAuthentication=no -o ConnectTimeout=15 "$SSH_USER@$SERVER_IP"
fi
