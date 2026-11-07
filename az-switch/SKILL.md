---
name: az-switch
description: "Script interactivo para cambiar entre suscripciones de Azure CLI. Limpia sesiones existentes y permite seleccionar cualquiera de las 7 suscripciones disponibles (Equilibrio, Cloudpolar, EANx, Equilibrio Agencia Digital). USE FOR: switch subscription, change subscription, az switch, cambiar suscripción, seleccionar suscripción, login azure, az login. DO NOT USE FOR: managing resources (use specific az-cli skills), deploying (use deploy skills)."
---

# az-switch

## Overview

Script interactivo (`az-switch.sh`) que limpia todas las sesiones de Azure CLI y permite seleccionar a cuál suscripción conectarse. Maneja múltiples tenants y usuarios.

## Subscriptions

| # | Nombre | Subscription ID | Tenant | Usuario |
|---|--------|-----------------|--------|---------|
| 1 | Kerido App | `17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d` | equilibrio.agency | andres.ramirez@equilibrio.agency |
| 2 | Equilibrio Agency | `d7e6b7c4-14b3-4432-92f8-fa7291545f9c` | equilibrio.agency | andres.ramirez@equilibrio.agency |
| 3 | Equilibrio Inc | `59e3e368-f4da-4343-9e98-fb5c9beb5584` | equilibrio.agency | andres.ramirez@equilibrio.agency |
| 4 | ZIBI | `b523e5a4-65c3-4975-8eca-38501d014f01` | equilibrio.agency | andres.ramirez@equilibrio.agency |
| 5 | Cloudpolar | `18229496-3f08-4317-9bf4-ae39bc036185` | cloudpolar.onmicrosoft.com | andres.ramirez@equilibrio.agency |
| 6 | EANx | `9e550582-6a6d-4719-90a2-60a0cf413731` | universidadean.edu.co | (otro usuario) |
| 7 | Equilibrio Agencia Digital | `9aaf3019-6817-458a-9322-42cb21e97c27` | NetserAD | (otro usuario) |

## Script Location

`/Volumes/MacExtDisk/Documents/Equilibrio/Equilibrio/Tecnologia/az-switch.sh`

## Usage

```bash
# Ejecutar directamente
./az-switch.sh

# O con bash
bash az-switch.sh
```

## Script Content

```bash
#!/bin/bash
# az-switch.sh - Azure Subscription Switcher

GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}Limpiando sesiones de Azure...${NC}"
az account clear

PS3=$'\nSelecciona una opción: '
options=(
  "Kerido App"
  "Equilibrio Agency"
  "Equilibrio Inc"
  "ZIBI"
  "Cloudpolar"
  "EANx"
  "Equilibrio Agencia Digital"
  "Salir"
)

select opt in "${options[@]}"; do
  case $opt in
    "Kerido App")
      SUB_ID="17cb1f05-fb64-4ed6-8af0-9a1fcd79d40d"
      TENANT=""
      break
      ;;
    "Equilibrio Agency")
      SUB_ID="d7e6b7c4-14b3-4432-92f8-fa7291545f9c"
      TENANT=""
      break
      ;;
    "Equilibrio Inc")
      SUB_ID="59e3e368-f4da-4343-9e98-fb5c9beb5584"
      TENANT=""
      break
      ;;
    "ZIBI")
      SUB_ID="b523e5a4-65c3-4975-8eca-38501d014f01"
      TENANT=""
      break
      ;;
    "Cloudpolar")
      SUB_ID="18229496-3f08-4317-9bf4-ae39bc036185"
      TENANT=""
      break
      ;;
    "EANx")
      SUB_ID="9e550582-6a6d-4719-90a2-60a0cf413731"
      TENANT="--tenant universidadean.edu.co"
      break
      ;;
    "Equilibrio Agencia Digital")
      SUB_ID="9aaf3019-6817-458a-9322-42cb21e97c27"
      TENANT="--tenant NetserAD"
      break
      ;;
    "Salir")
      echo "Saliendo..."
      exit 0
      ;;
    *)
      echo -e "${RED}Opción inválida${NC}"
      ;;
  esac
done

echo -e "${CYAN}Iniciando sesión...${NC}"
az login $TENANT

az account set --subscription "$SUB_ID"

echo ""
echo -e "${GREEN}✓ Conectado a:${NC}"
az account show --query "{Nombre:name, SubscriptionId:id, Usuario:user.name}" -o table
```

## Critical Rules

1. Siempre ejecutar `az account clear` antes del login
2. Para opciones 1-5 (mismo usuario): `az login` sin tenant
3. Para opción 6 (EANx): `az login --tenant universidadean.edu.co`
4. Para opción 7 (Equilibrio Agencia Digital): `az login --tenant NetserAD`
5. Confirmar conexión con `az account show` al final
