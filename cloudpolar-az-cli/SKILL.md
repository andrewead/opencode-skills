---
name: cloudpolar-az-cli
description: Azure CLI connection to cloudpolar.onmicrosoft.com subscription (18229496-3f08-4317-9bf4-ae39bc036185). Auto-verifies subscription on load and manages Resource Groups, VMs, App Services, VNets, and NSGs. All mutations require --what-if preview + explicit user confirmation. NEVER run destructive/mutating commands without confirmation.
---

# cloudpolar-az-cli

## Overview

Use this skill to interact with Azure resources under the **cloudpolar.onmicrosoft.com** tenant via `az` CLI: authentication, subscription verification, and resource management (RG, VM, App Service, VNet, NSG). All mutating operations run in build mode (what-if preview) with mandatory user confirmation.

## Auto-Verification (MANDATORY — run on every skill load)

Before executing any Azure operation, verify the correct subscription is active:

```bash
az account show --query "{Name:name, SubscriptionId:id, State:state, User:user.name}" -o table
```

**If `SubscriptionId` is NOT `18229496-3f08-4317-9bf4-ae39bc036185`:**

```bash
az account set --subscription 18229496-3f08-4317-9bf4-ae39bc036185
az account show --query "{Name:name, SubscriptionId:id, State:state}" -o table
```

If `State` is not `Enabled` or authentication fails, stop and prompt the user:

```bash
az login
az account set --subscription 18229496-3f08-4317-9bf4-ae39bc036185
az account show --query "{Name:name, SubscriptionId:id, State:state, User:user.name}" -o table
```

**Never proceed with resource operations until the active subscription is confirmed as `18229496-3f08-4317-9bf4-ae39bc036185` with `State: Enabled`.**

## Prerequisites

- `az` CLI installed and up to date: `az upgrade`
- Active account configured: `az account show`
- User must have at least `Contributor` on the subscription `18229496-3f08-4317-9bf4-ae39bc036185`

## Safety Classification

Every command is labeled with one of:

| Label | Meaning | Execution Rule |
|-------|---------|---------------|
| **READ** | Read-only, no side effects | Execute freely |
| **MUTATE** | Creates, updates, or deletes resources | Require `--what-if` preview + explicit user confirmation before execution |

## Build Mode Pattern (MANDATORY for all MUTATE commands)

For any mutating operation, follow this 3-step pattern:

### Step 1 — Preview with --what-if

For ARM template deployments:

```bash
az deployment group what-if \
  --resource-group <rg-name> \
  --template-file <template.json> \
  --parameters @<params.json>
```

For direct resource commands that support `--dry-run`:

```bash
az resource update --dry-run --ids <resource-id> --set properties.xxx=value
```

For commands without built-in dry-run, explain the effect explicitly to the user before asking for confirmation.

### Step 2 — Ask for explicit confirmation

Present the what-if output (or the explanation of the effect) to the user and ask:

> The above changes will be applied. Proceed? (yes/no)

**Do not proceed unless the user replies "yes" or "y".**

### Step 3 — Execute only after confirmation

```bash
az deployment group create \
  --resource-group <rg-name> \
  --template-file <template.json> \
  --parameters @<params.json>
```

**Never skip the what-if/dry-run step. Never execute a MUTATE command without explicit user confirmation.**

---

## Core Workflows

### 1. Authentication & Subscription

| Command | Label |
|---------|-------|
| Login interactively | `az login` |
| Login with scope | `az login --scope https://management.azure.com/.default` |
| List all subscriptions | `az account list --query "[].{Name:name, Id:id, State:state}" -o table` | READ |
| Show active subscription | `az account show --query "{Name:name, Id:id, State:state, User:user.name}" -o table` | READ |
| Set subscription | `az account set --subscription <name-or-id>` | READ |
| Get access token | `az account get-access-token --resource https://management.azure.com --query accessToken -o tsv` | READ |

### 2. Resource Groups (RG)

#### READ commands

```bash
# List all resource groups
az group list --query "[].{Name:name, Location:location}" -o table

# Show a specific resource group
az group show --name <rg-name> \
  --query "{Name:name, Location:location, ProvisioningState:properties.provisioningState}"

# List resources in a resource group
az resource list --resource-group <rg-name> \
  --query "[].{Name:name, Type:type, Location:location}" -o table
```

#### MUTATE commands (require what-if + confirmation)

```bash
# Create resource group
# Step 1: State the action
echo "Will create resource group '<rg-name>' in location <location> (e.g., eastus, centralus, westeurope)"
# Step 2: Ask for confirmation
# Step 3: Execute
az group create --name <rg-name> --location <location> \
  --tags "Environment=Production" "ManagedBy=CloudPolar"

# Delete resource group
# Step 1: List resources that will be deleted
az resource list --resource-group <rg-name> \
  --query "[].{Name:name, Type:type}" -o table
# Step 2: Ask for confirmation with explicit list of affected resources
echo "ALL resources in <rg-name> will be permanently deleted."
# Step 3: Execute
az group delete --name <rg-name> --yes --no-wait

# Update resource group tags
# Step 1: Show current tags
az group show --name <rg-name> --query tags
# Step 2: Ask for confirmation
# Step 3: Execute
az group update --name <rg-name> --set tags.Environment=Staging
```

### 3. Virtual Machines (VM)

#### READ commands

```bash
# List all VMs
az vm list --query "[].{Name:name, RG:resourceGroup, Location:location, \
  Size:hardwareProfile.vmSize, Power:powerState}" -o table

# List VMs in a resource group
az vm list --resource-group <rg-name> --query "[].{Name:name, Size:hardwareProfile.vmSize, \
  Power:powerState, OS:storageProfile.osDisk.osType, PrivateIP:privateIps, PublicIP:publicIps}" -o table

# Show VM details
az vm show --resource-group <rg-name> --name <vm-name> --query \
  "{Name:name, Size:hardwareProfile.vmSize, Power:powerState, OS:storageProfile.osDisk.osType, \
   Location:location, ProvisioningState:provisioningState, Tags:tags}"

# List VM sizes available in a region
az vm list-sizes --location <location> \
  --query "[].{Name:name, CPUs:numberOfCores, RAM:memoryInMB}" -o table

# List VM network interfaces
az vm nic list --resource-group <rg-name> --vm-name <vm-name>

# Show VM NIC details
az vm nic show --resource-group <rg-name> --vm-name <vm-name> --nic <nic-name>

# Get VM public IP
az vm list-ip-addresses --resource-group <rg-name> --name <vm-name> \
  --query "[].virtualMachine.network.{PrivateIP:privateIpAddresses[0], \
    PublicIP:publicIpAddresses[0].ipAddress}" -o table
```

#### MUTATE commands (require what-if + confirmation)

```bash
# Create VM (via ARM template for what-if support)
# 1. Prepare arm-template.json with VM configuration
# 2. Preview:
az deployment group what-if \
  --resource-group <rg-name> \
  --template-file <path/to/vm-template.json> \
  --parameters vmName=<vm-name> adminUsername=<user> adminPassword=<pass>
# 3. Confirm with user
# 4. Execute:
az deployment group create \
  --resource-group <rg-name> \
  --template-file <path/to/vm-template.json> \
  --parameters vmName=<vm-name> adminUsername=<user> adminPassword=<pass>

# Stop VM
echo "Will STOP and DEALLOCATE VM '<vm-name>'. VM will not be billed while stopped. Proceed?"
az vm stop --resource-group <rg-name> --name <vm-name>

# Start VM
echo "Will START VM '<vm-name>'. Billing will resume. Proceed?"
az vm start --resource-group <rg-name> --name <vm-name>

# Restart VM
echo "Will RESTART VM '<vm-name>'. There will be a brief downtime. Proceed?"
az vm restart --resource-group <rg-name> --name <vm-name>

# Deallocate VM
echo "Will DEALLOCATE VM '<vm-name>'. Public IP may change unless static. Proceed?"
az vm deallocate --resource-group <rg-name> --name <vm-name>

# Resize VM
# Step 1: Show available sizes
az vm list-sizes --resource-group <rg-name> --vm-name <vm-name> \
  --query "[].{Name:name, CPUs:numberOfCores, RAM:memoryInMB}" -o table
# Step 2: Ask for target size and confirmation ("VM will be restarted during resize.")
# Step 3: Execute
az vm resize --resource-group <rg-name> --name <vm-name> --size Standard_D2s_v3

# Delete VM
# Step 1: Show VM and associated resources that will be deleted
az vm show --resource-group <rg-name> --name <vm-name> \
  --query "{VM:name, OS:storageProfile.osDisk.name, NICs:networkProfile.networkInterfaces[].id}"
# Step 2: Confirm (disks and NICs will be permanently deleted)
# Step 3: Execute
az vm delete --resource-group <rg-name> --name <vm-name> --yes

# Delete VM (keep disks and NICs — safer option)
az vm delete --resource-group <rg-name> --name <vm-name> --yes --force-deletion false
```

### 4. App Services

#### READ commands

```bash
# List all App Services
az webapp list --query "[].{Name:name, RG:resourceGroup, Location:location, \
  State:state}" -o table

# List App Services in a resource group
az webapp list --resource-group <rg-name> --query "[].{Name:name, State:state, \
  DefaultHostName:defaultHostName, Plan:serverFarmId}" -o table

# Show details
az webapp show --resource-group <rg-name> --name <app-name> --query \
  "{Name:name, State:state, DefaultHostName:defaultHostName, \
   Runtime:siteConfig.linuxFxVersion, Auth:siteAuthEnabled}"

# Get config
az webapp config show --resource-group <rg-name> --name <app-name>

# Connection strings
az webapp config connection-string list --resource-group <rg-name> --name <app-name> \
  --query "[].{Name:name, Type:type}" -o table

# App settings (names only — values are sensitive)
az webapp config appsettings list --resource-group <rg-name> --name <app-name> \
  --query "[].{Name:name, SlotSetting:slotSetting}" -o table

# List backup configurations
az webapp config backup list --resource-group <rg-name> --webapp-name <app-name> \
  --query "[].{Name:name, Created:created, Finished:finished, Status:status}" -o table

# Show deployment slots
az webapp deployment slot list --resource-group <rg-name> --name <app-name> \
  --query "[].{Name:name, State:state, DefaultHostName:defaultHostName}" -o table

# Log stream (tail)
az webapp log tail --resource-group <rg-name> --name <app-name>
```

#### MUTATE commands (require what-if + confirmation)

```bash
# Create App Service Plan
echo "Will create App Service Plan '<plan-name>' with SKU <sku> (e.g., B1, S1, P1v3) \
  in region <location>. Billing will start immediately."
az appservice plan create \
  --resource-group <rg-name> \
  --name <plan-name> \
  --location <location> \
  --sku <sku> \
  --is-linux

# Create Web App
echo "Will create Web App '<app-name>' on plan '<plan-name>' in RG '<rg-name>' \
  with runtime <runtime> (e.g., 'PHP:8.2', 'NODE:20-lts', 'PYTHON:3.11')."
az webapp create \
  --resource-group <rg-name> \
  --plan <plan-name> \
  --name <app-name> \
  --runtime "<runtime>"

# Update app settings
# Step 1: Show current setting names
az webapp config appsettings list --resource-group <rg-name> --name <app-name> \
  --query "[].{Name:name}" -o table
# Step 2: Ask confirmation (NEVER show sensitive values in plain text)
# Step 3: Execute
az webapp config appsettings set --resource-group <rg-name> --name <app-name> \
  --settings KEY1=value1 KEY2=value2

# Add custom domain binding
echo "Will bind custom domain '<domain>' to app '<app-name>'."
az webapp config hostname add --resource-group <rg-name> --webapp-name <app-name> \
  --hostname <domain>

# Add SSL binding
az webapp config ssl bind --resource-group <rg-name> \
  --certificate-thumbprint <thumbprint> --name <app-name> --ssl-type SNI

# Swap deployment slots
echo "Will swap slot '<source-slot>' with production slot of '<app-name>'. Immediate."
az webapp deployment slot swap --resource-group <rg-name> --name <app-name> \
  --slot <source-slot> --target-slot production

# Stop App Service
az webapp stop --resource-group <rg-name> --name <app-name>

# Start App Service
az webapp start --resource-group <rg-name> --name <app-name>

# Restart App Service
az webapp restart --resource-group <rg-name> --name <app-name>

# Delete App Service
az webapp show --resource-group <rg-name> --name <app-name> \
  --query "{Name:name, DefaultHostName:defaultHostName}"
# Confirm before executing:
az webapp delete --resource-group <rg-name> --name <app-name>

# Delete App Service Plan
echo "Will delete App Service Plan '<plan-name>'. ALL apps on this plan will stop."
az appservice plan delete --resource-group <rg-name> --name <plan-name> --yes
```

### 5. Virtual Networks (VNet) & Network Security Groups (NSG)

#### READ commands

```bash
# List all VNets
az network vnet list --query "[].{Name:name, RG:resourceGroup, Location:location, \
  AddressSpace:addressSpace.addressPrefixes, Subnets:join(',', subnets[*].name)}" -o table

# Show VNet details
az network vnet show --resource-group <rg-name> --name <vnet-name>

# List subnets in a VNet
az network vnet subnet list --resource-group <rg-name> --vnet-name <vnet-name> \
  --query "[].{Name:name, AddressPrefix:addressPrefix, NSG:networkSecurityGroup.id, \
    Delegations:delegations[].serviceName}" -o table

# Show subnet
az network vnet subnet show --resource-group <rg-name> --vnet-name <vnet-name> \
  --name <subnet-name>

# List all NSGs
az network nsg list --query "[].{Name:name, RG:resourceGroup, Location:location}" -o table

# List NSGs in a resource group with associations
az network nsg list --resource-group <rg-name> \
  --query "[].{Name:name, Location:location, Subnets:subnets[].id, NICs:networkInterfaces[].id}" -o table

# Show NSG with rules
az network nsg show --resource-group <rg-name> --name <nsg-name> \
  --query "{Name:name, Location:location, \
    DefaultRules:defaultSecurityRules[].{Name:name, Priority:priority, \
      Direction:direction, Access:access}, \
    CustomRules:securityRules[].{Name:name, Priority:priority, \
      Direction:direction, Access:access, Protocol:protocol, \
      Source:sourceAddressPrefix, Destination:destinationAddressPrefix, \
      Port:destinationPortRange}}" -o table

# List network interfaces
az network nic list --resource-group <rg-name> \
  --query "[].{Name:name, PrivateIP:ipConfigurations[0].privateIPAddress, \
    PublicIP:ipConfigurations[0].publicIPAddress.ipAddress, \
    VNetSubnet:ipConfigurations[0].subnet.id, NSG:networkSecurityGroup.id}" -o table

# List public IPs
az network public-ip list --resource-group <rg-name> \
  --query "[].{Name:name, IP:ipAddress, Allocation:publicIPAllocationMethod, \
    SKU:sku.name}" -o table
```

#### MUTATE commands (require what-if + confirmation)

```bash
# Create VNet
echo "Will create VNet '<vnet-name>' in RG '<rg-name>' at location '<location>' \
  with address space '<address-prefix>' (e.g., 10.0.0.0/16)."
az network vnet create \
  --resource-group <rg-name> \
  --name <vnet-name> \
  --location <location> \
  --address-prefix <address-prefix> \
  --tags "Environment=Production" "ManagedBy=CloudPolar"

# Create subnet
echo "Will create subnet '<subnet-name>' in VNet '<vnet-name>' \
  with address prefix '<subnet-prefix>' (e.g., 10.0.1.0/24)."
az network vnet subnet create \
  --resource-group <rg-name> \
  --vnet-name <vnet-name> \
  --name <subnet-name> \
  --address-prefix <subnet-prefix>

# Create subnet with NSG attached
az network vnet subnet create \
  --resource-group <rg-name> \
  --vnet-name <vnet-name> \
  --name <subnet-name> \
  --address-prefix <subnet-prefix> \
  --network-security-group <nsg-name>

# Create NSG
echo "Will create NSG '<nsg-name>' in RG '<rg-name>' at location '<location>'."
az network nsg create \
  --resource-group <rg-name> \
  --name <nsg-name> \
  --location <location> \
  --tags "Environment=Production" "ManagedBy=CloudPolar"

# Create NSG rule
echo "Will add rule '<rule-name>': \
  (Priority: <priority>, Direction: <inbound/outbound>, \
  Protocol: <TCP/UDP/ICMP/*>, Port: <port>, Source: <source>, Access: <Allow/Deny>)"
az network nsg rule create \
  --resource-group <rg-name> \
  --nsg-name <nsg-name> \
  --name <rule-name> \
  --priority <priority> \
  --direction <direction> \
  --protocol <protocol> \
  --source-address-prefixes <source-cidr> \
  --source-port-ranges '*' \
  --destination-address-prefixes <dest-cidr> \
  --destination-port-ranges <port> \
  --access <Allow|Deny>

# Update NSG rule (show before/after)
az network nsg rule show --resource-group <rg-name> --nsg-name <nsg-name> \
  --name <rule-name>
az network nsg rule update \
  --resource-group <rg-name> \
  --nsg-name <nsg-name> \
  --name <rule-name> \
  --access Deny

# Associate NSG with subnet
echo "Will associate NSG '<nsg-name>' with subnet '<subnet-name>' in VNet '<vnet-name>'."
az network vnet subnet update \
  --resource-group <rg-name> \
  --vnet-name <vnet-name> \
  --name <subnet-name> \
  --network-security-group <nsg-name>

# Peer VNets
echo "Will create VNet peering from '<vnet1>' to '<vnet2>'. Bidirectional requires reverse."
az network vnet peering create \
  --resource-group <rg-name> \
  --vnet-name <vnet1-name> \
  --name <peering-name> \
  --remote-vnet <vnet2-id> \
  --allow-vnet-access

# Delete NSG rule
az network nsg rule delete --resource-group <rg-name> --nsg-name <nsg-name> \
  --name <rule-name>

# Delete NSG
echo "Will delete NSG '<nsg-name>'. Subnets/NICs will lose their security rules."
az network nsg delete --resource-group <rg-name> --name <nsg-name>

# Delete subnet
echo "Will delete subnet '<subnet-name>' from VNet '<vnet-name>'."
az network vnet subnet delete --resource-group <rg-name> --vnet-name <vnet-name> \
  --name <subnet-name>

# Delete VNet
echo "Will delete VNet '<vnet-name>' and ALL its subnets and peerings."
az network vnet delete --resource-group <rg-name> --name <vnet-name>
```

---

## 6. Resource Queries & Insights

#### READ commands

```bash
# Count resources by type in a resource group
az resource list --resource-group <rg-name> --query "[].type" -o tsv | sort | uniq -c | sort -rn

# List all resources across all resource groups
az resource list --query "[].{Name:name, Type:type, RG:resourceGroup, Location:location}" -o table

# List resources by tag
az resource list --tag "Environment=Production" \
  --query "[].{Name:name, Type:type, RG:resourceGroup}" -o table

# Show resource by ID
az resource show --ids <resource-id>

# Activity log (last 24h)
az monitor activity-log list --resource-group <rg-name> --offset 1d \
  --query "[].{Time:eventTimestamp, Operation:operationName.value, \
    Status:status.value, Resource:resourceId}" -o table

# List locations available for this subscription
az account list-locations --query "[].{Name:name, DisplayName:displayName}" -o table

# List resource providers and their registration state
az provider list --query "[?registrationState=='Registered'].namespace" -o tsv | sort
```

---

## 7. ARM Template Deployment Pattern

For any resource creation or bulk update, use ARM templates to get `--what-if` support:

```bash
# Preview
az deployment group what-if \
  --resource-group <rg-name> \
  --template-file <template.json> \
  --parameters @<params.json>

# Confirm with user (mandatory)

# Execute
az deployment group create \
  --resource-group <rg-name> \
  --template-file <template.json> \
  --parameters @<params.json>

# Validate template only (no deployment)
az deployment group validate \
  --resource-group <rg-name> \
  --template-file <template.json>
```

---

## Troubleshooting

| Issue | Command |
|-------|---------|
| Not logged in | `az login` |
| Wrong subscription | `az account set --subscription 18229496-3f08-4317-9bf4-ae39bc036185` |
| Token expired | `az account get-access-token --resource https://management.azure.com` |
| Insufficient permissions | `az role assignment list --assignee $(az ad signed-in-user show --query id -o tsv) --scope /subscriptions/18229496-3f08-4317-9bf4-ae39bc036185 --query "[].roleDefinitionName" -o table` |
| Resource provider not registered | `az provider register --namespace <Provider.Namespace>` |
| Check available regions | `az account list-locations --query "[].{Name:name, DisplayName:displayName}" -o table` |
| `ERROR: Failed to authenticate` | `az login --scope https://management.azure.com/.default` |

## Quick Links

- Tenant: cloudpolar.onmicrosoft.com
- Tenant ID: `a23352fe-9b9a-45be-b0a6-17f6fa26cdda`
- Subscription ID: `18229496-3f08-4317-9bf4-ae39bc036185`
- Azure Portal: `https://portal.azure.com/#@/resource/subscriptions/18229496-3f08-4317-9bf4-ae39bc036185/overview`
- ARM Portal: `https://portal.azure.com/#view/HubsExtension/BrowseAll`

## Critical Rules

1. **Auto-verify subscription** on every skill load — must match `18229496-3f08-4317-9bf4-ae39bc036185`
2. **READ commands** can execute freely
3. **MUTATE commands** require `--what-if`/`--dry-run` preview + explicit user confirmation (yes/no)
4. **Never skip confirmation** for destructive operations (delete, deallocate, stop)
5. **Show affected resources** before any delete operation
6. **Default tags** for new resources: `Environment=Production ManagedBy=CloudPolar`
