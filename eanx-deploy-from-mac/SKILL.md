---
name: eanx-deploy-from-mac
description: "Deploys EANx services (web, API, B2B) from macOS to AKS via ACR. Detects local architecture (arm64 vs amd64) and uses docker buildx when cross-compilation is needed. USE FOR: deploy eanx, desplegar eanx, eanx deploy, deploy from mac, desplegar desde mac. DO NOT USE FOR: non-EANx projects, deploy on Linux CI, Azure Functions deploys."
---

# EANx Deploy from Mac

Deploy EANx services from macOS Apple Silicon to AKS clusters via Azure Container Registry. Automatically detects architecture mismatch and uses `docker buildx` for cross-compilation when needed.

## Pre-Execution Requirements

> **MANDATORY:** Before starting, verify these prerequisites:

1. **Azure CLI authenticated**
   ```bash
   az account show --query "{sub:name, tenant:tenantId}" -o table
   ```

2. **Docker running**
   ```bash
   docker info --format '{{.ServerVersion}}'
   ```

3. **kubectl available**
   ```bash
   kubectl version --client --short
   ```

4. **Local architecture detected**
   ```bash
   ARCH=$(uname -m)
   echo "Local architecture: $ARCH"
   ```

## Variables to Collect from User

| Variable | Description | Example | Required |
|----------|-------------|---------|----------|
| `REPO_DIR` | Path to the repo directory | `eanx-web-andrew` | Yes |
| `ENVIRONMENT` | Target environment | `dev` or `prod` | Yes |
| `UPSTREAM_BRANCH` | Branch to pull from upstream (if any) | `upstream/development` | No |

## Workflow

### Step 1: Detect Architecture & Platform Needs

Run this to determine if cross-compilation is needed:

```bash
ARCH=$(uname -m)
echo "Local architecture: $ARCH"

# Check if Dockerfile targets a different platform
DOCKERFILE_PLATFORM=$(grep -i "^FROM.*--platform=" Dockerfile 2>/dev/null | head -1 | sed 's/.*--platform=\([^ ]*\).*/\1/')
echo "Dockerfile target platform: ${DOCKERFILE_PLATFORM:-not specified}"

# Determine if buildx is needed
NEED_BUILDX=false
if [ "$ARCH" = "arm64" ] && [ "$DOCKERFILE_PLATFORM" = "linux/amd64" ]; then
  NEED_BUILDX=true
  echo "CROSS-COMPILATION REQUIRED: arm64 Mac -> amd64 target"
  echo "Will use: docker buildx build --platform linux/amd64 --no-cache --load"
elif [ "$ARCH" = "x86_64" ] && [ "$DOCKERFILE_PLATFORM" = "linux/arm64" ]; then
  NEED_BUILDX=true
  echo "CROSS-COMPILATION REQUIRED: x86_64 Mac -> arm64 target"
  echo "Will use: docker buildx build --platform linux/arm64 --no-cache --load"
else
  echo "No cross-compilation needed"
  echo "Will use: docker build"
fi
```

> **CRITICAL:** `--no-cache` is MANDATORY when switching platforms. Docker reuses cached layers from the host architecture, producing wrong-platform images silently.

### Step 2: Pull from Upstream (Optional)

Only if the user requested a pull:

```bash
cd /Volumes/MacExtDisk/Documents/Equilibrio/EAN/Eanx/<REPO_DIR>

# Ensure upstream remote exists
git remote get-url upstream || echo "No upstream remote configured"

# Fetch and merge
git fetch upstream
git checkout -b <branch> upstream/<branch>  # or merge if branch exists
git merge upstream/<branch>

# Resolve conflicts if any
git status  # check for CONFLICT markers
```

### Step 3: Extract Deploy Configuration from deploy.sh

Parse the `deploy.sh` to extract:
- **ACR name:** grep for `az acr login -n <name>` (usually `creanx` or `crdeveanx`)
- **Image tag:** grep for `docker build -t <image>` (extract full image:tag)
- **Kubeconfig:** grep for `--kubeconfig <path>` (usually `~/.kube/config.dev` or `~/.kube/config.prod`)
- **Manifest files:** grep for `-f <file>` after kubectl commands

```bash
# Extract ACR name
ACR_NAME=$(grep -oP 'az acr login -n \K\S+' deploy.sh)
echo "ACR: $ACR_NAME"

# Extract full image:tag
IMAGE=$(grep -oP 'docker build -t \K\S+' deploy.sh)
echo "Image: $IMAGE"

# Extract kubeconfig
KUBECONFIG_PATH=$(grep -oP '--kubeconfig\s+\K\S+' deploy.sh | head -1)
# Expand ~ to home directory
KUBECONFIG_PATH=$(eval echo $KUBECONFIG_PATH)
echo "Kubeconfig: $KUBECONFIG_PATH"

# Extract manifest files (YAML files)
MANIFESTS=$(grep -oP 'kubectl.*-f \K\S+' deploy.sh | sort -u)
echo "Manifests: $MANIFESTS"
```

### Step 4: ACR Login

```bash
az acr login -n $ACR_NAME
echo "ACR login successful: $ACR_NAME"
```

### Step 5: Docker Build

```bash
if [ "$NEED_BUILDX" = true ]; then
  echo "Building with buildx for cross-compilation..."
  docker buildx build --platform $DOCKERFILE_PLATFORM --no-cache -t $IMAGE --load .
else
  echo "Building with standard docker build..."
  docker build -t $IMAGE .
fi

# Verify image architecture
BUILT_ARCH=$(docker inspect $IMAGE --format '{{.Architecture}}')
echo "Built image architecture: $BUILT_ARCH"
```

### Step 6: Push to ACR

```bash
docker push $IMAGE
echo "Push complete: $IMAGE"
```

### Step 7: Deploy to Kubernetes

```bash
for manifest in $MANIFESTS; do
  echo "Deleting old resources from $manifest..."
  kubectl --kubeconfig $KUBECONFIG_PATH delete -f $manifest --ignore-not-found
done

for manifest in $MANIFESTS; do
  echo "Applying $manifest..."
  kubectl --kubeconfig $KUBECONFIG_PATH apply -f $manifest
done
```

### Step 8: Verify Deployment

```bash
# Wait for pod to be ready
echo "Waiting for deployment to be ready..."
sleep 10

# Get namespace from manifest
NAMESPACE=$(grep -oP 'namespace:\s*\K\S+' kuber/*.yml | head -1)

# Get selector from deployment
SELECTOR=$(kubectl --kubeconfig $KUBECONFIG_PATH get deployment -n $NAMESPACE -o jsonpath='{.items[0].spec.selector.matchLabels}' 2>/dev/null | grep -oP '"\K[^"]+' | head -1)

# Show pod status
kubectl --kubeconfig $KUBECONFIG_PATH get pods -n $NAMESPACE -l $SELECTOR
```

## Complete Deploy Script (Auto-generated)

When the user asks to deploy, generate and run this script:

```bash
#!/bin/bash
set -e

# === CONFIGURATION ===
REPO_DIR="<REPO_DIR>"
REPO_PATH="/Volumes/MacExtDisk/Documents/Equilibrio/EAN/Eanx/$REPO_DIR"
cd "$REPO_PATH"

echo "=== EANx Deploy from Mac ==="
echo "Repository: $REPO_DIR"
echo "Working directory: $REPO_PATH"

# === STEP 1: Architecture Detection ===
ARCH=$(uname -m)
DOCKERFILE_PLATFORM=$(grep -i "^FROM.*--platform=" Dockerfile | head -1 | sed 's/.*--platform=\([^ ]*\).*/\1/')
NEED_BUILDX=false

if [ "$ARCH" = "arm64" ] && [ "$DOCKERFILE_PLATFORM" = "linux/amd64" ]; then
  NEED_BUILDX=true
  echo "ARCHITECTURE: arm64 -> cross-compile to $DOCKERFILE_PLATFORM"
fi

# === STEP 2: Parse deploy.sh ===
ACR_NAME=$(grep -oP 'az acr login -n \K\S+' deploy.sh)
IMAGE=$(grep -oP 'docker build -t \K\S+' deploy.sh)
KUBECONFIG_PATH=$(grep -oP '--kubeconfig\s+\K\S+' deploy.sh | head -1)
KUBECONFIG_PATH=$(eval echo $KUBECONFIG_PATH)
MANIFESTS=$(grep -oP 'kubectl.*-f \K\S+' deploy.sh | sort -u)

echo "ACR: $ACR_NAME"
echo "Image: $IMAGE"
echo "Kubeconfig: $KUBECONFIG_PATH"
echo "Manifests: $MANIFESTS"

# === STEP 3: ACR Login ===
echo "--- ACR Login ---"
az acr login -n $ACR_NAME

# === STEP 4: Docker Build ===
echo "--- Docker Build ---"
if [ "$NEED_BUILDX" = true ]; then
  docker buildx build --platform $DOCKERFILE_PLATFORM --no-cache -t $IMAGE --load .
else
  docker build -t $IMAGE .
fi

# Verify
BUILT_ARCH=$(docker inspect $IMAGE --format '{{.Architecture}}')
echo "Built image architecture: $BUILT_ARCH"

if [ "$NEED_BUILDX" = true ] && [ "$BUILT_ARCH" != "amd64" ]; then
  echo "ERROR: Expected amd64 but got $BUILT_ARCH"
  exit 1
fi

# === STEP 5: Push ===
echo "--- Push to ACR ---"
docker push $IMAGE

# === STEP 6: Deploy K8s ===
echo "--- Kubernetes Deploy ---"
for manifest in $MANIFESTS; do
  kubectl --kubeconfig $KUBECONFIG_PATH delete -f $manifest --ignore-not-found 2>/dev/null || true
done

for manifest in $MANIFESTS; do
  kubectl --kubeconfig $KUBECONFIG_PATH apply -f $manifest
done

# === STEP 7: Verify ===
echo "--- Verification ---"
sleep 10
NAMESPACE=$(grep -oP 'namespace:\s*\K\S+' kuber/*.yml | head -1)
kubectl --kubeconfig $KUBECONFIG_PATH get pods -n $NAMESPACE -l web=$(grep -oP 'name:\s*\K\S+' kuber/*.yml | head -1) 2>/dev/null || \
kubectl --kubeconfig $KUBECONFIG_PATH get pods -n $NAMESPACE

echo "=== Deploy Complete ==="
```

## Troubleshooting

| Síntoma | Causa | Fix |
|---------|-------|-----|
| `no match for platform in manifest: not found` | Imagen arm64 en cluster amd64 | Rebuild: `docker buildx build --platform linux/amd64 --no-cache -t <image> --load .` |
| `401 Unauthorized` al pull image | ACR no vinculado al AKS | `az aks update -n <cluster> -g <rg> --attach-acr <acr>` |
| `ImagePullBackOff` | Imagen no existe o tag incorrecto | Verificar `docker images` y repetir push |
| `context was not found for specified context` | kubeconfig no tiene el contexto | `az aks get-credentials --resource-group <rg> --name <cluster>` |
| Docker build muy lento | QEMU emulation para cross-compile | Normal en arm64->amd64, considerar CI en amd64 |
| `error: failed to solve: canceled` | Build timeout | Aumentar timeout, o ejecutar pasos individuales |
| Merge conflict al hacer pull | Conflictos en upstream | Resolver manualmente, `git mergetool` o editar archivos |

## Key File Paths

| File | Purpose |
|------|---------|
| `deploy.sh` | Deploy script in each repo (parses ACR, image, kubeconfig) |
| `Dockerfile` | Container build definition (contains `--platform` flag) |
| `kuber/*.yml` | Kubernetes manifests (Deployment, Service, Ingress) |
| `~/.kube/config.dev` | Dev cluster kubeconfig (AKS-EanX-Dev) |
| `~/.kube/config.prod` | Prod cluster kubeconfig (AKS-eanx) |

## ACR Registry Reference

| Registry | Repos |
|----------|-------|
| `crdeveanx.azurecr.io` | eanx-web (dev) |
| `creanx.azurecr.io` | All APIs, B2B sites (prod) |

## Notes

- `--no-cache` is **mandatory** when building with `--platform` on a different architecture. Without it, Docker silently reuses cached layers from the host architecture.
- The `--load` flag loads the built image into local Docker (needed for `docker push`).
- The `deploy.sh` in `eanx-web-andrew` has a bug: `docker build` runs before `az acr login`. The skill fixes this by doing login first.
- When running `kubectl delete` followed by `apply`, there's a brief window of downtime. For zero-downtime, consider `kubectl rollout restart` instead.
- The cert-manager webhook errors (`webhook.cert-manager.io/v1beta1`) are harmless warnings and can be ignored.
