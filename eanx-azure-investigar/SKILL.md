---
name: eanx-azure-investigar
description: Azure CLI connection to EANx subscription (9e550582-6a6d-4719-90a2-60a0cf413731). Auto-verifies subscription on load. Manages AKS clusters, Resource Groups, and read-only operations for Dev and Prod environments. Use when the user needs to inspect EANx infrastructure, check cluster status, view pods, services, or deployments on AKS-EanX-Dev or AKS-eanx.
---

# eanx-azure-investigar

## Overview

Interact with EANx Azure infrastructure via `az` CLI and `az aks`.
Auto-verifies subscription on every load.

## Subscription Details

- **Subscription Name:** Microsoft Azure Enterprise
- **Subscription ID:** `9e550582-6a6d-4719-90a2-60a0cf413731`
- **Azure Portal:** https://portal.azure.com/#@/resource/subscriptions/9e550582-6a6d-4719-90a2-60a0cf413731/overview

## Auto-Verification (MANDATORY — run on every skill load)

Before executing any Azure operation, verify the correct subscription is active:

```bash
az account show --query "{Name:name, SubscriptionId:id, State:state, User:user.name}" -o table
```

**If `SubscriptionId` is NOT `9e550582-6a6d-4719-90a2-60a0cf413731`:**

```bash
az account set --subscription 9e550582-6a6d-4719-90a2-60a0cf413731
az account show --query "{Name:name, SubscriptionId:id, State:state}" -o table
```

If `State` is not `Enabled` or authentication fails, stop and prompt the user:

```bash
az login
az account set --subscription 9e550582-6a6d-4719-90a2-60a0cf413731
az account show --query "{Name:name, SubscriptionId:id, State:state, User:user.name}" -o table
```

**Never proceed with resource operations until the active subscription is confirmed as `9e550582-6a6d-4719-90a2-60a0cf413731` with `State: Enabled`.**

---

## VPN Connections (Split Tunneling)

Both EANx VPNs are configured in NetworkManager with **split tunneling** (`ipv4.never-default yes`): only the resources behind the VPN go through `tun0`/`tun1`; internet traffic uses the normal WiFi/LAN connection.

| Connection | Server | VPN Subnet | Routed Resources | Notes |
|------------|--------|------------|------------------|-------|
| **EANx Prod** | `40.76.188.65:1194` (OpenVPN TLS) | `10.8.0.0/24` | `172.18.142.5/32` (DB Prod) | DB Prod is VPN-only |
| **EANx Dev** | `20.230.16.216:1194` (OpenVPN TLS) | `10.8.0.0/24` | *(none — DB Dev is public)* | DB Dev reachable without VPN |

> Both VPNs use the **same subnet** `10.8.0.0/24` — connecting both simultaneously is possible but ambiguous for intra-VPN traffic; prefer connecting one at a time.

### Connect / Disconnect

```bash
# Connect (choose one)
nmcli connection up "EANx Prod"
nmcli connection up "EANx Dev"

# Disconnect
nmcli connection down "EANx Prod"
nmcli connection down "EANx Dev"

# Status
nmcli connection show --active | grep -i eanx
ip route | grep tun
```

### Certificates

| VPN | CA / Cert / Key / tls-crypt |
|-----|------------------------------|
| EANx Prod | `/home/rambar/.cert/nm-openvpn/eanx-{ca,cert,key,tls-crypt}.pem` |
| EANx Dev | `/home/rambar/.cert/nm-openvpn/dev-eanx-{ca,cert,key,tls-crypt}.pem` |

Keys are **unencrypted** (no passphrase). Source profiles: `~/Documents/Equilibrio/EAN/vpn/{prod,dev}-eanx.ovpn`.

### Add a new VPN-only resource

```bash
nmcli connection modify "EANx Prod" +ipv4.routes "<IP>/32"
nmcli connection down "EANx Prod" && nmcli connection up "EANx Prod"
```

---

## Environments

| Environment | Cluster Name | Resource Group | Location | K8s Version | Nodes | VM Size |
|-------------|--------------|----------------|----------|-------------|-------|---------|
| **Development** | AKS-EanX-Dev | RG-DevEanXEq | eastus2 | 1.25.15 | 2 | Standard_B2ms |
| **Production** | AKS-eanx | RG-EanXProdu | eastus | 1.25.15 | 1 | Standard_D4as_v4 |

### Related Resource Groups

| RG | Location | Purpose |
|----|----------|---------|
| RG-DevEanXEq | eastus2 | Dev environment |
| RG-EanXProdu | eastus | Production environment |
| RG-Apps-Ean | eastus2 | Apps |
| RG-SeguridadEan | eastus2 | Security |

---

## Connect to AKS

### Get credentials (first time or refresh)

```bash
# Development
az aks get-credentials --resource-group RG-DevEanXEq --name AKS-EanX-Dev

# Production
az aks get-credentials --resource-group RG-EanXProdu --name AKS-eanx
```

### Switch context

```bash
# Development
kubectl config use-context AKS-EanX-Dev

# Production
kubectl config use-context AKS-eanx
```

### Verify current context

```bash
kubectl config current-context
```

---

## READ Operations (all free to execute)

### Cluster Status

```bash
# Cluster info
kubectl cluster-info

# Node status
kubectl get nodes

# Component status
kubectl get componentstatuses
```

### Pods

```bash
# All namespaces
kubectl get pods -A

# Specific namespace
kubectl get pods -n <namespace>

# With additional info (node, IP, restarts)
kubectl get pods -o wide

# Detailed pod info
kubectl describe pod <pod-name> -n <namespace>
```

### Services

```bash
# All namespaces
kubectl get svc -A

# Specific namespace
kubectl get svc -n <namespace>
```

### Deployments

```bash
# All namespaces
kubectl get deployments -A

# Specific namespace
kubectl get deployments -n <namespace>

# Detailed deployment info
kubectl describe deployment <name> -n <namespace>
```

### StatefulSets

```bash
kubectl get statefulsets -A
kubectl get statefulsets -n <namespace>
```

### DaemonSets

```bash
kubectl get daemonsets -A
kubectl get daemonsets -n <namespace>
```

### Namespaces

```bash
kubectl get namespaces
```

### Events

```bash
# All events sorted by time
kubectl get events -A --sort-by='.lastTimestamp'

# Events for specific namespace
kubectl get events -n <namespace>
```

### Logs

```bash
# Pod logs
kubectl logs <pod-name> -n <namespace>

# Last N lines
kubectl logs <pod-name> -n <namespace> --tail=100

# Previous instance (if crashed)
kubectl logs <pod-name> -n <namespace> --previous

# Follow logs
kubectl logs <pod-name> -n <namespace> -f
```

---

## Resource Groups (READ)

```bash
# List all resource groups
az group list --query "[].{Name:name, Location:location}" -o table

# List resources in a group
az resource list --resource-group <rg-name> --query "[].{Name:name, Type:type}" -o table

# Show RG details
az group show --name <rg-name> --query "{Name:name, Location:location, ProvisioningState:properties.provisioningState}"
```

---

## Quick Health Check

Run this to get a quick overview of cluster health:

```bash
# Development
echo "=== DEV CLUSTER ===" && \
kubectl config use-context AKS-EanX-Dev && \
kubectl get nodes && \
echo "--- Pods with issues ---" \
kubectl get pods -A | grep -E "CrashLoop|Error|Pending"

# Production
echo "=== PROD CLUSTER ===" && \
kubectl config use-context AKS-eanx && \
kubectl get nodes && \
echo "--- Pods with issues ---" \
kubectl get pods -A | grep -E "CrashLoop|Error|Pending"
```

---

## Troubleshooting

| Issue | Command |
|-------|---------|
| Not logged in | `az login` |
| Wrong subscription | `az account set --subscription 9e550582-6a6d-4719-90a2-60a0cf413731` |
| Can't connect to cluster | `az aks get-credentials --resource-group <rg> --name <cluster>` |
| kubectl not found | `az aks install-cli` |
| Token expired | `az account get-access-token --resource https://management.azure.com` |
| Context not found | `az aks get-credentials --resource-group <rg> --name <cluster> --overwrite-existing` |
| VPN fails to connect | Verify cert files exist in `~/.cert/nm-openvpn/` (see VPN section above) |
| VPN connected but no internet | Verify `ipv4.never-default yes` and default route via WiFi/LAN |
| VPN-only resource unreachable | Add its IP with `nmcli connection modify "EANx Prod" +ipv4.routes "<IP>/32"` and reconnect |

---

## Critical Rules

1. **Auto-verify subscription** on every skill load — must match `9e550582-6a6d-4719-90a2-60a0cf413731`
2. **READ-only** by default — never mutate without explicit user confirmation
3. **Always confirm** before any destructive operation (delete, scale down, restart)
4. **Show affected resources** before any delete operation
5. **Default behavior:** always ask user which environment (Dev/Prod) before running commands
