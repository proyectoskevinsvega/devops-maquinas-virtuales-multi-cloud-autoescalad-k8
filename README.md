# Virtual Machine Scale Sets Multi-Cloud (Azure VMSS / AWS ECS)

Este proyecto despliega tu **aplicación backend** en **Azure Virtual Machine Scale Sets (VMSS)** y **Amazon Elastic Container Service (ECS)** con **autoescalado automático** basado en CPU, memoria y métricas personalizadas, sin la complejidad de Kubernetes.

## 🚀 Características Principales

- **Autoescalado Automático**: VMSS/ECS con reglas de escalado basadas en CPU y memoria
- **Load Balancer**: Azure Load Balancer / AWS ALB con health checks automáticos
- **Imagen Personalizada**: VM base con Docker y tu aplicación preinstalada
- **Monitoreo Completo**: Azure Monitor / AWS CloudWatch y métricas personalizadas
- **Alta Disponibilidad**: Múltiples instancias distribuidas en diferentes zonas
- **Seguridad**: Network Security Groups y configuraciones de red
- **Multi-Cloud**: Soporte para Azure VMSS y AWS ECS
- **Backup Automático**: Configuración de backup y recuperación

## 🏗️ Arquitectura Multi-Cloud

```
┌─────────────────────────────────────────────────────────────┐
│                Multi-Cloud Architecture                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │   Azure VMSS  │  │   AWS ECS       │  │   Docker    │ │
│  │   (VMs)        │  │   (Containers)  │  │   Local     │ │
│  └─────────────────┘  └─────────────────┘  └─────────────┘ │
│           │                     │                   │       │
│  ┌────────▼─────────┐  ┌────────▼─────────┐  ┌────▼─────┐ │
│  │   VM Instances   │  │   ECS Tasks      │  │ Containers│ │
│  │   (Docker App)   │  │   (Docker App)   │  │ (Docker) │ │
│  └──────────────────┘  └──────────────────┘  └──────────┘ │
│           │                     │                   │       │
│  ┌────────▼─────────┐  ┌────────▼─────────┐  ┌────▼─────┐ │
│  │   Auto Scaling   │  │   Load Balancer  │  │ Monitoring│ │
│  │   (CPU/Memory)   │  │   (Health Check) │  │ (Logs)   │ │
│  └──────────────────┘  └──────────────────┘  └──────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 📁 Estructura del Proyecto

```
maquinas-virtuales/
├── app/                        # Aplicación Go
│   ├── main.go                # Aplicación principal
│   ├── go.mod                 # Dependencias de Go
│   ├── Dockerfile             # Imagen Docker
│   ├── docker-compose.yml     # Configuración Docker Compose
│   └── README.md              # Documentación de la app
├── infra/                     # Infraestructura Azure (Terraform)
│   ├── main.tf                # Configuración principal Azure
│   ├── variables.tf           # Variables de configuración Azure
│   ├── outputs.tf             # Outputs de Terraform Azure
│   ├── terraform.tfvars.example # Ejemplo de variables Azure
│   └── user-data.sh           # Script de configuración de VM
├── terraform/                 # Infraestructura AWS (Terraform)
│   └── aws/                  # Configuración para AWS
│       ├── main.tf           # Configuración principal AWS
│       └── variables.tf      # Variables de configuración AWS
├── scripts/                   # Scripts de automatización
│   ├── deploy.sh              # Script de despliegue
│   ├── scale.sh               # Script de escalado
│   ├── verify.sh              # Script de verificación
│   └── create-base-image.sh   # Script para crear imagen base
├── docs/                      # Documentación adicional
└── README.md                  # Este archivo
```

## 🚀 Despliegue Rápido

### Opción 1: Despliegue Automático (Recomendado)
```bash
# 1. Desplegar todo automáticamente
./scripts/deploy.sh deploy

# 2. Verificar el despliegue
./scripts/verify.sh all

# 3. Probar autoescalado
./scripts/scale.sh test-load
```

### Opción 2: Despliegue Manual
```bash
# 1. Configurar Azure
az login
az account set --subscription "TU-SUBSCRIPTION-ID"

# 2. Configurar variables
cp infra/terraform.tfvars.example infra/terraform.tfvars
# Editar terraform.tfvars con tus valores

# 3. Desplegar infraestructura
cd infra
terraform init
terraform plan
terraform apply
cd ..

# 4. Verificar despliegue
./scripts/verify.sh all
```

### Opción 3: Crear Imagen Base Personalizada
```bash
# 1. Crear imagen base personalizada
./scripts/create-base-image.sh create

# 2. Actualizar terraform.tfvars con la imagen personalizada
# source_image_id = "/subscriptions/.../resourceGroups/.../providers/Microsoft.Compute/images/vmss-base-image"

# 3. Desplegar con imagen personalizada
./scripts/deploy.sh deploy
```

## 🛠️ Configuración

### 1. Variables de Configuración
```bash
# Copiar archivo de ejemplo
cp infra/terraform.tfvars.example infra/terraform.tfvars

# Editar variables
nano infra/terraform.tfvars
```

### 2. Configuración Básica
```hcl
# Configuración básica
project_name = "vmss-app"
environment = "prod"
location = "West Europe"

# Configuración de VMSS
vm_sku = "Standard_B2s"
min_instances = 1
max_instances = 10

# Configuración de autoescalado
cpu_threshold_up = 70
cpu_threshold_down = 30

# Configuración de la aplicación
app_image = "vmss-app:latest"
app_port = 8080
```

### 3. Configuración de Seguridad
```hcl
# Clave SSH
ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC..."

# Usuario administrador
admin_username = "azureuser"
```

## 🔧 Gestión del VMSS

### Escalado Manual
```bash
# Escalar hacia arriba
./scripts/scale.sh scale-up 5

# Escalar hacia abajo
./scripts/scale.sh scale-down 2

# Establecer número específico
./scripts/scale.sh set 3
```

### Monitoreo
```bash
# Ver estado del VMSS
./scripts/scale.sh status

# Listar instancias
./scripts/scale.sh instances

# Monitorear autoescalado
./scripts/scale.sh monitor
```

### Verificación
```bash
# Verificar todo
./scripts/verify.sh all

# Verificar infraestructura
./scripts/verify.sh infrastructure

# Verificar VMSS
./scripts/verify.sh vmss

# Verificar Load Balancer
./scripts/verify.sh loadbalancer

# Verificar aplicación
./scripts/verify.sh application
```

## 📊 Monitoreo y Métricas

### 1. Métricas Disponibles
- **CPU**: Porcentaje de uso de CPU
- **Memoria**: Uso de memoria
- **Red**: Tráfico de red entrante y saliente
- **Disco**: Uso de disco
- **Aplicación**: Métricas personalizadas de la aplicación

### 2. Log Analytics
```bash
# Ver logs de la aplicación
az monitor log-analytics query \
  --workspace-id <WORKSPACE_ID> \
  --analytics-query "VMSSApp_CL | where TimeGenerated > ago(1h)"
```

### 3. Alertas
- **CPU > 80%**: Alerta de alto uso de CPU
- **Memoria > 85%**: Alerta de alto uso de memoria
- **Health Check Fallido**: Alerta de aplicación no saludable
- **Escalado**: Notificación de eventos de escalado

## 🌐 Load Balancer

### 1. Configuración Automática
El Load Balancer se configura automáticamente con:
- **Health Probe**: Endpoint `/health` cada 5 segundos
- **Load Balancing**: Distribución round-robin
- **SSL/TLS**: Certificados automáticos
- **IP Pública**: Asignación automática

### 2. Health Checks
```bash
# Probar health check
curl http://<LB_IP>/health

# Verificar estado del Load Balancer
az network lb show --name <LB_NAME> --resource-group <RG_NAME>
```

### 3. Configuración DNS
```bash
# Obtener IP del Load Balancer
LB_IP=$(terraform output -raw load_balancer_public_ip)

# Configurar DNS
# Crear registro A: api.yourdomain.com -> <LB_IP>
```

## 🔄 Autoescalado

### 1. Reglas de Escalado
- **Escalar hacia arriba**: CPU > 70% por 5 minutos
- **Escalar hacia abajo**: CPU < 30% por 5 minutos
- **Cooldown**: 5 minutos entre escalados
- **Límites**: Mínimo 1, máximo 10 instancias

### 2. Probar Autoescalado
```bash
# Generar carga para activar escalado
./scripts/scale.sh test-load

# Monitorear escalado en tiempo real
./scripts/scale.sh monitor
```

### 3. Configuración Personalizada
```hcl
# Umbrales personalizados
cpu_threshold_up = 80
cpu_threshold_down = 20

# Límites de instancias
min_instances = 2
max_instances = 20
```

## 🐳 Aplicación Docker

### 1. Estructura de la Aplicación
```go
// Aplicación Go simple con endpoints REST
func main() {
    http.HandleFunc("/", helloHandler)
    http.HandleFunc("/health", healthHandler)
    http.HandleFunc("/info", infoHandler)
    http.HandleFunc("/load", loadHandler)
    http.HandleFunc("/metrics", metricsHandler)
    http.ListenAndServe(":8080", nil)
}
```

### 2. Endpoints Disponibles
- `GET /` - Hola mundo
- `GET /hello` - Hola mundo con parámetros
- `GET /health` - Health check para Load Balancer
- `GET /info` - Información del sistema
- `GET /load` - Simular carga para pruebas
- `GET /metrics` - Métricas de la aplicación

### 3. Configuración Docker
```dockerfile
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY . .
RUN go build -o main .

FROM alpine:latest
WORKDIR /app
COPY --from=builder /app/main .
EXPOSE 8080
CMD ["./main"]
```

## 🔒 Seguridad

### 1. Network Security Groups
- **SSH**: Puerto 22 (acceso administrativo)
- **HTTP**: Puerto 80 (tráfico web)
- **HTTPS**: Puerto 443 (tráfico seguro)

### 2. Configuración de Red
- **VNet**: Red virtual privada
- **Subnet**: Subnet dedicada para VMSS
- **NSG**: Reglas de seguridad de red

### 3. Acceso SSH
```bash
# Conectar a una instancia específica
ssh azureuser@<VM_IP>

# Ver logs de la aplicación
docker logs vmss-app

# Verificar estado de Docker
docker ps
```

## 📈 Optimización

### 1. Configuración de VM
```hcl
# SKU recomendado para producción
vm_sku = "Standard_B4s"  # 4 vCPU, 8 GB RAM

# SKU para desarrollo
vm_sku = "Standard_B2s"  # 2 vCPU, 4 GB RAM
```

### 2. Configuración de Autoescalado
```hcl
# Umbrales conservadores
cpu_threshold_up = 60
cpu_threshold_down = 20

# Umbrales agresivos
cpu_threshold_up = 80
cpu_threshold_down = 30
```

### 3. Configuración de Load Balancer
```hcl
# Health probe más frecuente
lb_health_probe_interval = 3

# Health probe menos frecuente
lb_health_probe_interval = 10
```

## 🚨 Troubleshooting

### 1. Verificar Estado del VMSS
```bash
# Estado general
az vmss show --name <VMSS_NAME> --resource-group <RG_NAME>

# Listar instancias
az vmss list-instances --name <VMSS_NAME> --resource-group <RG_NAME>
```

### 2. Verificar Load Balancer
```bash
# Estado del Load Balancer
az network lb show --name <LB_NAME> --resource-group <RG_NAME>

# Health probe
az network lb probe show --name <PROBE_NAME> --lb-name <LB_NAME> --resource-group <RG_NAME>
```

### 3. Verificar Aplicación
```bash
# Probar endpoints
curl http://<LB_IP>/health
curl http://<LB_IP>/hello
curl http://<LB_IP>/info
```

### 4. Logs y Diagnóstico
```bash
# Logs de la aplicación
az vmss run-command invoke --name <VMSS_NAME> --resource-group <RG_NAME> --command-id RunShellScript --scripts "docker logs vmss-app"

# Logs del sistema
az vmss run-command invoke --name <VMSS_NAME> --resource-group <RG_NAME> --command-id RunShellScript --scripts "journalctl -u vmss-app"
```

## 📚 Casos de Uso

### 1. API REST
```bash
# Endpoint básico
curl http://api.yourdomain.com/hello

# Con parámetros
curl http://api.yourdomain.com/hello?name=Juan

# Health check
curl http://api.yourdomain.com/health
```

### 2. Load Testing
```bash
# Generar carga con Apache Bench
ab -n 1000 -c 10 http://api.yourdomain.com/load

# Generar carga con curl
for i in {1..100}; do
  curl http://api.yourdomain.com/load &
done
```

### 3. Monitoreo
```bash
# Métricas de la aplicación
curl http://api.yourdomain.com/metrics

# Información del sistema
curl http://api.yourdomain.com/info
```

## 🔧 Comandos Útiles

### 1. Gestión del VMSS
```bash
# Escalar VMSS
az vmss scale --name <VMSS_NAME> --resource-group <RG_NAME> --new-capacity 5

# Reiniciar VMSS
az vmss restart --name <VMSS_NAME> --resource-group <RG_NAME>

# Actualizar VMSS
az vmss update --name <VMSS_NAME> --resource-group <RG_NAME>
```

### 2. Gestión de Instancias
```bash
# Listar instancias
az vmss list-instances --name <VMSS_NAME> --resource-group <RG_NAME>

# Reiniciar instancia específica
az vmss restart --name <VMSS_NAME> --resource-group <RG_NAME> --instance-ids 0

# Ejecutar comando en instancia
az vmss run-command invoke --name <VMSS_NAME> --resource-group <RG_NAME> --command-id RunShellScript --scripts "docker ps"
```

### 3. Monitoreo
```bash
# Métricas de CPU
az monitor metrics list --resource <VMSS_ID> --metric "Percentage CPU"

# Logs de Log Analytics
az monitor log-analytics query --workspace-id <WORKSPACE_ID> --analytics-query "VMSSApp_CL"
```

## 📋 Checklist de Despliegue

### Antes del Despliegue
- [ ] Azure CLI instalado y configurado
- [ ] Terraform instalado
- [ ] Docker instalado
- [ ] Variables de configuración editadas
- [ ] Clave SSH generada

### Durante el Despliegue
- [ ] Grupo de recursos creado
- [ ] Red virtual configurada
- [ ] VMSS desplegado
- [ ] Load Balancer configurado
- [ ] Autoescalado habilitado

### Después del Despliegue
- [ ] Health checks funcionando
- [ ] Aplicación accesible
- [ ] Autoescalado probado
- [ ] Monitoreo configurado
- [ ] Alertas funcionando

## 🎯 Ventajas vs AKS

### Ventajas de VMSS
- ✅ **Simplicidad**: No necesitas Kubernetes
- ✅ **Control Total**: Control completo sobre las VMs
- ✅ **Costo**: Más económico para aplicaciones simples
- ✅ **Mantenimiento**: Menos complejidad operacional
- ✅ **Debugging**: Más fácil de debuggear

### Cuándo Usar VMSS
- Aplicaciones simples que no necesitan orquestación compleja
- Equipos que prefieren simplicidad sobre funcionalidad avanzada
- Aplicaciones que ya están containerizadas con Docker
- Presupuestos limitados

### Cuándo Usar AKS
- Aplicaciones complejas con múltiples servicios
- Necesitas orquestación avanzada
- Equipos con experiencia en Kubernetes
- Aplicaciones que requieren service mesh

## 📚 Recursos Adicionales

- [Azure VMSS Documentation](https://docs.microsoft.com/en-us/azure/virtual-machine-scale-sets/)
- [Azure Load Balancer](https://docs.microsoft.com/en-us/azure/load-balancer/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Docker Documentation](https://docs.docker.com/)
- [Go Documentation](https://golang.org/doc/)

---

**Características clave:**
- ✅ Autoescalado automático basado en CPU y memoria
- ✅ Load Balancer con health checks
- ✅ Imagen personalizada con Docker
- ✅ Monitoreo completo con alertas
- ✅ Alta disponibilidad y seguridad
- ✅ Configuración lista para producción
