# VMSS App - Aplicación de Ejemplo para Virtual Machine Scale Sets

Esta es una aplicación Go simple diseñada para ejecutarse en Azure Virtual Machine Scale Sets (VMSS) con autoescalado automático.

## 🚀 Características

- **Aplicación Go**: Simple y eficiente
- **Docker**: Containerizada y lista para producción
- **Health Checks**: Endpoints de salud para monitoreo
- **Métricas**: Información del sistema y aplicación
- **CORS**: Configurado para acceso desde cualquier origen
- **Logging**: Logs estructurados para monitoreo

## 📁 Estructura del Proyecto

```
app/
├── main.go              # Aplicación principal
├── go.mod              # Dependencias de Go
├── Dockerfile          # Imagen de Docker
├── docker-compose.yml  # Configuración de Docker Compose
└── README.md           # Este archivo
```

## 🛠️ Desarrollo Local

### 1. Instalar dependencias
```bash
go mod download
```

### 2. Ejecutar en desarrollo
```bash
go run main.go
```

### 3. Probar endpoints
```bash
# Hola mundo
curl http://localhost:8080/hello

# Health check
curl http://localhost:8080/health

# Información del sistema
curl http://localhost:8080/info

# Métricas
curl http://localhost:8080/metrics
```

## 🐳 Docker

### 1. Construir imagen
```bash
docker build -t vmss-app:latest .
```

### 2. Ejecutar contenedor
```bash
docker run -p 8080:8080 vmss-app:latest
```

### 3. Usar Docker Compose
```bash
docker-compose up -d
```

### 4. Probar aplicación
```bash
curl http://localhost/hello
```

## 🔗 Endpoints Disponibles

| Endpoint | Descripción | Método |
|----------|-------------|---------|
| `/` | Hola mundo | GET |
| `/hello` | Hola mundo | GET |
| `/health` | Health check | GET |
| `/info` | Información del sistema | GET |
| `/load` | Simular carga | GET |
| `/metrics` | Métricas de la aplicación | GET |

### Ejemplos de Respuesta

#### GET /hello
```json
{
  "message": "¡Hola desde la VM! 🚀",
  "timestamp": 1703123456,
  "version": "1.0.0",
  "hostname": "vmss-instance-001",
  "instance_id": "vmss-instance-001",
  "environment": "production",
  "status": "running",
  "uptime": "2h30m15s",
  "load": "normal",
  "memory": "available",
  "cpu": "idle"
}
```

#### GET /health
```json
{
  "status": "healthy",
  "timestamp": 1703123456,
  "version": "1.0.0",
  "hostname": "vmss-instance-001",
  "uptime": "2h30m15s"
}
```

#### GET /metrics
```json
{
  "app": {
    "version": "1.0.0",
    "hostname": "vmss-instance-001",
    "instance_id": "vmss-instance-001",
    "environment": "production",
    "uptime": 9015.5
  },
  "system": {
    "status": "running",
    "load": "normal",
    "memory": "available",
    "cpu": "idle"
  },
  "timestamp": 1703123456
}
```

## 🌐 Variables de Entorno

| Variable | Descripción | Valor por Defecto |
|-----------|-------------|-------------------|
| `PORT` | Puerto de la aplicación | `8080` |
| `ENVIRONMENT` | Entorno de ejecución | `production` |
| `INSTANCE_ID` | ID de la instancia | `vmss-instance` |

## 🔧 Configuración para VMSS

### 1. Imagen Docker
```bash
# Construir imagen
docker build -t vmss-app:latest .

# Etiquetar para Azure Container Registry
docker tag vmss-app:latest your-registry.azurecr.io/vmss-app:latest

# Subir a ACR
docker push your-registry.azurecr.io/vmss-app:latest
```

### 2. Script de Inicio
```bash
#!/bin/bash
# startup.sh

# Instalar Docker si no está instalado
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    systemctl start docker
    systemctl enable docker
fi

# Instalar Docker Compose si no está instalado
if ! command -v docker-compose &> /dev/null; then
    curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
fi

# Crear directorio de la aplicación
mkdir -p /opt/vmss-app
cd /opt/vmss-app

# Descargar docker-compose.yml
curl -o docker-compose.yml https://raw.githubusercontent.com/tu-repo/vmss-app/main/docker-compose.yml

# Configurar variables de entorno
export INSTANCE_ID=$(hostname)
export ENVIRONMENT=production

# Iniciar aplicación
docker-compose up -d
```

### 3. Cloud-Init
```yaml
#cloud-config
package_update: true
package_upgrade: true

packages:
  - curl
  - wget
  - git

runcmd:
  - curl -fsSL https://get.docker.com -o get-docker.sh
  - sh get-docker.sh
  - systemctl start docker
  - systemctl enable docker
  - curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
  - chmod +x /usr/local/bin/docker-compose
  - mkdir -p /opt/vmss-app
  - cd /opt/vmss-app
  - curl -o docker-compose.yml https://raw.githubusercontent.com/tu-repo/vmss-app/main/docker-compose.yml
  - export INSTANCE_ID=$(hostname)
  - export ENVIRONMENT=production
  - docker-compose up -d

write_files:
  - path: /opt/vmss-app/startup.sh
    content: |
      #!/bin/bash
      cd /opt/vmss-app
      export INSTANCE_ID=$(hostname)
      export ENVIRONMENT=production
      docker-compose up -d
    permissions: '0755'
```

## 📊 Monitoreo

### 1. Health Checks
```bash
# Verificar salud de la aplicación
curl http://localhost:8080/health

# Verificar con wget
wget --spider http://localhost:8080/health
```

### 2. Métricas
```bash
# Obtener métricas
curl http://localhost:8080/metrics

# Verificar información del sistema
curl http://localhost:8080/info
```

### 3. Logs
```bash
# Ver logs de Docker
docker logs vmss-app

# Ver logs con Docker Compose
docker-compose logs -f
```

## 🚨 Troubleshooting

### 1. Verificar que la aplicación esté corriendo
```bash
# Verificar procesos
ps aux | grep main

# Verificar puerto
netstat -tlnp | grep 8080

# Verificar Docker
docker ps | grep vmss-app
```

### 2. Verificar conectividad
```bash
# Probar localmente
curl http://localhost:8080/health

# Probar desde otra máquina
curl http://VM_IP:8080/health
```

### 3. Verificar logs
```bash
# Logs de la aplicación
docker logs vmss-app

# Logs del sistema
journalctl -u docker
```

## 🎯 Casos de Uso

### 1. API REST
```bash
# Endpoint básico
curl http://api.yourdomain.com/hello

# Con información del sistema
curl http://api.yourdomain.com/info
```

### 2. Load Testing
```bash
# Generar carga
for i in {1..100}; do
  curl http://api.yourdomain.com/load &
done
```

### 3. Monitoreo
```bash
# Health check
curl http://api.yourdomain.com/health

# Métricas
curl http://api.yourdomain.com/metrics
```

## 🔒 Seguridad

### 1. Usuario no-root
La aplicación se ejecuta con un usuario no-root para mayor seguridad.

### 2. Variables de entorno
Sensible data se maneja a través de variables de entorno.

### 3. Health checks
Endpoints de salud para monitoreo y alertas.

## 📚 Recursos Adicionales

- [Go Documentation](https://golang.org/doc/)
- [Docker Documentation](https://docs.docker.com/)
- [Azure VMSS Documentation](https://docs.microsoft.com/en-us/azure/virtual-machine-scale-sets/)
- [Cloud-Init Documentation](https://cloudinit.readthedocs.io/)

---

**¡Tu aplicación está lista para VMSS!** 🚀
