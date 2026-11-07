---
name: gcp-cli
description: 'Manage Google Cloud Platform projects, IAM, services, VMs, storage, Cloud SQL, App Engine, Cloud Run, Firebase, and billing using gcloud. USE FOR: GCP administration and resource inspection. DO NOT USE FOR: Azure or AWS resources.'
---

# GCP CLI Skill

## Descripción
Conexión CLI a Google Cloud Platform (GCP) para administrar proyectos, servicios y recursos.

## Requisitos
- Google Cloud SDK instalado (`brew install --cask google-cloud-sdk`)
- Cuenta de Google Workspace con permisos en la organización
- Autenticación completada (`gcloud auth login`)

## Configuración

### Autenticación
```bash
# Login con cuenta Workspace
gcloud auth login

# Configurar proyecto por defecto
gcloud config set project PROJECT_ID

# Verificar configuración actual
gcloud config list
```

### Organización
- **Organización:** equilibrio.agency
- **ID:** 1002161996419
- **Cuenta principal:** andres.ramirez@equilibrio.agency

## Comandos Frecuentes

### Listar Proyectos
```bash
# Listar todos los proyectos activos
gcloud projects list --format="table(projectId,name,lifecycleState)"

# Listar proyectos por nombre
gcloud projects list --filter="name:My Project" --format="table(projectId,name)"

# Listar proyectos por estado
gcloud projects list --filter="lifecycleState=ACTIVE" --format="table(projectId,name)"
```

### Verificar Permisos
```bash
# Ver owners de un proyecto
gcloud projects get-iam-policy PROJECT_ID --format="table(bindings.members,bindings.role)" --filter="bindings.role:roles/owner"

# Ver todos los permisos de un proyecto
gcloud projects get-iam-policy PROJECT_ID --format="table(bindings.members,bindings.role)"

# Ver permisos a nivel de organización
gcloud organizations get-iam-policy ORG_ID --format="table(bindings.members,bindings.role)"
```

### Servicios y Recursos
```bash
# Listar servicios habilitados
gcloud services list --project=PROJECT_ID --format="table(config.name)"

# Listar VMs
gcloud compute instances list --project=PROJECT_ID --format="table(name,zone,status)"

# Listar buckets de Storage
gcloud storage buckets list --project=PROJECT_ID --format="table(name,location)"

# Listar instancias de Cloud SQL
gcloud sql instances list --project=PROJECT_ID --format="table(name,databaseVersion,status)"

# Listar servicios de App Engine
gcloud app services list --project=PROJECT_ID

# Listar servicios de Cloud Run
gcloud run services list --project=PROJECT_ID --format="table(metadata.name,status.url)"
```

### Firebase
```bash
# Listar aplicaciones Firebase
gcloud firebase android apps list --project=PROJECT_ID
gcloud firebase ios apps list --project=PROJECT_ID
gcloud firebase web apps list --project=PROJECT_ID

# Ver configuración de Firebase
gcloud firebase projects:list --project=PROJECT_ID
```

### Billing
```bash
# Listar cuentas de billing
gcloud billing accounts list

# Verificar billing de un proyecto
gcloud billing accounts list --project=PROJECT_ID

# Vincular proyecto a billing
gcloud billing accounts projects link PROJECT_ID --billing-account=BILLING_ACCOUNT_ID
```

### Eliminar Proyectos
```bash
# ⚠️ OPERACIÓN IRREVERSIBLE - Borra el proyecto permanentemente
gcloud projects delete PROJECT_ID

# Verificar estado de eliminación
gcloud projects list --filter="lifecycleState=DELETE_REQUESTED" --format="table(projectId,name)"
```

## Scripts Útiles

### Revisión Completa de Proyectos
```bash
#!/bin/bash
# Script para revisar todos los proyectos

PROJECTS=(
  "proyecto-1"
  "proyecto-2"
  "proyecto-3"
)

for project in "${PROJECTS[@]}"; do
  echo "=== $project ==="
  echo "Owner:"
  gcloud projects get-iam-policy $project --format="table(bindings.members,bindings.role)" --filter="bindings.role:roles/owner" 2>/dev/null
  echo "Servicios:"
  gcloud services list --project=$project --format="table(config.name)" 2>/dev/null | head -10
  echo "VMs:"
  gcloud compute instances list --project=$project --format="table(name,status)" 2>/dev/null | head -5
  echo "Buckets:"
  gcloud storage buckets list --project=$project --format="table(name)" 2>/dev/null | head -5
  echo ""
done
```

### Verificar Proyectos Sin Uso
```bash
#!/bin/bash
# Script para identificar proyectos sin recursos

for project in $(gcloud projects list --format="value(projectId)" --filter="lifecycleState=ACTIVE"); do
  echo "=== $project ==="
  
  # Verificar si tiene servicios habilitados
  services=$(gcloud services list --project=$project --format="value(config.name)" 2>/dev/null | wc -l)
  
  # Verificar si tiene VMs
  vms=$(gcloud compute instances list --project=$project --format="value(name)" 2>/dev/null | wc -l)
  
  # Verificar si tiene buckets
  buckets=$(gcloud storage buckets list --project=$project --format="value(name)" 2>/dev/null | wc -l)
  
  if [ $services -eq 0 ] && [ $vms -eq 0 ] && [ $buckets -eq 0 ]; then
    echo "⚠️ PROYECTO SIN RECURSOS - Candidato para eliminación"
  else
    echo "✅ Proyecto con recursos (Servicios: $services, VMs: $vms, Buckets: $buckets)"
  fi
  echo ""
done
```

## Mejores Prácticas

1. **Nomenclatura:** Usar nombres descriptivos para proyectos (ej: `equilibrio-app-prod`)
2. **Permisos:** Asignar permisos mínimos necesarios
3. **Billing:** Monitorear costos regularmente
4. **Limpieza:** Revisar y eliminar proyectos sin uso periódicamente
5. **Documentación:** Mantener registro de proyectos y su propósito

## Solución de Problemas

### Error: "does not have permission"
```bash
# Verificar permisos actuales
gcloud auth list
gcloud config get-value account

# Cambiar de cuenta si es necesario
gcloud auth login
```

### Error: "project not found"
```bash
# Verificar que el proyecto existe
gcloud projects describe PROJECT_ID

# Verificar acceso a la organización
gcloud organizations list
```

### Error: "billing account not found"
```bash
# Verificar cuentas de billing disponibles
gcloud billing accounts list

# Verificar si el proyecto tiene billing vinculado
gcloud billing accounts list --project=PROJECT_ID
```

## Referencias
- [Documentación oficial de gcloud](https://cloud.google.com/sdk/gcloud/reference)
- [Google Cloud IAM](https://cloud.google.com/iam/docs)
- [Firebase CLI](https://firebase.google.com/docs/cli)
