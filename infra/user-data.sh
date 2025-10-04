#!/bin/bash

# Script de user-data para VMSS
# Este script se ejecuta en cada VM cuando se inicia

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para logging
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✅ $1${NC}"
}

warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠️  $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ❌ $1${NC}"
    exit 1
}

# Variables de configuración
APP_IMAGE="${app_image}"
APP_PORT="${app_port}"
INSTANCE_ID=$(hostname)
ENVIRONMENT="production"

log "Iniciando configuración de VMSS para instancia: $INSTANCE_ID"

# Actualizar sistema
log "Actualizando sistema..."
apt-get update -y
apt-get upgrade -y

# Instalar dependencias básicas
log "Instalando dependencias básicas..."
apt-get install -y \
    curl \
    wget \
    git \
    unzip \
    jq \
    htop \
    net-tools \
    dnsutils \
    ca-certificates \
    gnupg \
    lsb-release

# Instalar Docker
log "Instalando Docker..."
if ! command -v docker &> /dev/null; then
    # Agregar clave GPG de Docker
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    # Agregar repositorio de Docker
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Actualizar repositorios
    apt-get update -y
    
    # Instalar Docker
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
    
    # Iniciar y habilitar Docker
    systemctl start docker
    systemctl enable docker
    
    # Agregar usuario azureuser al grupo docker
    usermod -aG docker azureuser
    
    success "Docker instalado correctamente"
else
    log "Docker ya está instalado"
fi

# Instalar Docker Compose
log "Instalando Docker Compose..."
if ! command -v docker-compose &> /dev/null; then
    # Descargar Docker Compose
    curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    
    # Hacer ejecutable
    chmod +x /usr/local/bin/docker-compose
    
    # Crear enlace simbólico
    ln -s /usr/local/bin/docker-compose /usr/bin/docker-compose
    
    success "Docker Compose instalado correctamente"
else
    log "Docker Compose ya está instalado"
fi

# Crear directorio de la aplicación
log "Creando directorio de la aplicación..."
mkdir -p /opt/vmss-app
cd /opt/vmss-app

# Crear archivo docker-compose.yml
log "Creando archivo docker-compose.yml..."
cat > docker-compose.yml << EOF
version: '3.8'

services:
  vmss-app:
    image: $APP_IMAGE
    container_name: vmss-app
    ports:
      - "80:$APP_PORT"
    environment:
      - PORT=$APP_PORT
      - ENVIRONMENT=$ENVIRONMENT
      - INSTANCE_ID=$INSTANCE_ID
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:$APP_PORT/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"
    networks:
      - vmss-network

networks:
  vmss-network:
    driver: bridge
EOF

# Crear script de inicio
log "Creando script de inicio..."
cat > /opt/vmss-app/startup.sh << 'EOF'
#!/bin/bash

# Script de inicio para VMSS App
cd /opt/vmss-app

# Exportar variables de entorno
export INSTANCE_ID=$(hostname)
export ENVIRONMENT=production
export PORT=8080

# Iniciar aplicación
docker-compose up -d

# Verificar que esté corriendo
sleep 10
if docker-compose ps | grep -q "Up"; then
    echo "✅ Aplicación iniciada correctamente"
else
    echo "❌ Error al iniciar la aplicación"
    exit 1
fi
EOF

# Hacer ejecutable el script
chmod +x /opt/vmss-app/startup.sh

# Crear script de monitoreo
log "Creando script de monitoreo..."
cat > /opt/vmss-app/monitor.sh << 'EOF'
#!/bin/bash

# Script de monitoreo para VMSS App
cd /opt/vmss-app

# Verificar estado de la aplicación
if docker-compose ps | grep -q "Up"; then
    echo "✅ Aplicación corriendo"
    
    # Verificar health check
    if curl -s http://localhost:8080/health | grep -q "healthy"; then
        echo "✅ Health check OK"
    else
        echo "❌ Health check falló"
        # Reiniciar aplicación
        docker-compose restart
    fi
else
    echo "❌ Aplicación no está corriendo, reiniciando..."
    docker-compose up -d
fi
EOF

# Hacer ejecutable el script de monitoreo
chmod +x /opt/vmss-app/monitor.sh

# Crear servicio systemd para la aplicación
log "Creando servicio systemd..."
cat > /etc/systemd/system/vmss-app.service << EOF
[Unit]
Description=VMSS App
After=docker.service
Requires=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/opt/vmss-app
ExecStart=/opt/vmss-app/startup.sh
ExecStop=/usr/bin/docker-compose down
ExecReload=/usr/bin/docker-compose restart
Restart=on-failure
RestartSec=10
User=azureuser
Group=azureuser

[Install]
WantedBy=multi-user.target
EOF

# Recargar systemd y habilitar servicio
systemctl daemon-reload
systemctl enable vmss-app.service

# Crear cron job para monitoreo
log "Creando cron job para monitoreo..."
echo "*/5 * * * * /opt/vmss-app/monitor.sh >> /var/log/vmss-app-monitor.log 2>&1" | crontab -u azureuser -

# Configurar logging
log "Configurando logging..."
mkdir -p /var/log/vmss-app
touch /var/log/vmss-app/app.log
touch /var/log/vmss-app/monitor.log

# Crear script de limpieza de logs
cat > /opt/vmss-app/cleanup-logs.sh << 'EOF'
#!/bin/bash

# Script de limpieza de logs
find /var/log/vmss-app -name "*.log" -mtime +7 -delete
docker system prune -f
EOF

chmod +x /opt/vmss-app/cleanup-logs.sh

# Agregar cron job para limpieza de logs
echo "0 2 * * * /opt/vmss-app/cleanup-logs.sh" | crontab -u azureuser -

# Configurar firewall
log "Configurando firewall..."
ufw --force enable
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp

# Configurar swap
log "Configurando swap..."
if [ ! -f /swapfile ]; then
    fallocate -l 2G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# Configurar límites del sistema
log "Configurando límites del sistema..."
cat >> /etc/security/limits.conf << EOF
azureuser soft nofile 65536
azureuser hard nofile 65536
azureuser soft nproc 32768
azureuser hard nproc 32768
EOF

# Configurar sysctl
log "Configurando sysctl..."
cat >> /etc/sysctl.conf << EOF
# Configuración de red para VMSS
net.core.somaxconn = 65535
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_max_syn_backlog = 65535
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_keepalive_intvl = 60
net.ipv4.tcp_keepalive_probes = 3
net.ipv4.tcp_fin_timeout = 30
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_tw_recycle = 1
net.ipv4.tcp_max_tw_buckets = 5000
EOF

# Aplicar configuración de sysctl
sysctl -p

# Crear script de información del sistema
log "Creando script de información del sistema..."
cat > /opt/vmss-app/system-info.sh << 'EOF'
#!/bin/bash

# Script de información del sistema
echo "=== INFORMACIÓN DEL SISTEMA ==="
echo "Hostname: $(hostname)"
echo "Fecha: $(date)"
echo "Uptime: $(uptime)"
echo "Memoria: $(free -h)"
echo "Disco: $(df -h)"
echo "CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)"
echo "Docker: $(docker --version)"
echo "Docker Compose: $(docker-compose --version)"
echo "Aplicación: $(docker-compose ps)"
echo "==============================="
EOF

chmod +x /opt/vmss-app/system-info.sh

# Iniciar la aplicación
log "Iniciando aplicación..."
cd /opt/vmss-app
export INSTANCE_ID=$INSTANCE_ID
export ENVIRONMENT=$ENVIRONMENT
export PORT=$APP_PORT

# Ejecutar script de inicio
./startup.sh

# Verificar que esté corriendo
sleep 30
if docker-compose ps | grep -q "Up"; then
    success "Aplicación iniciada correctamente"
    
    # Probar endpoints
    log "Probando endpoints..."
    if curl -s http://localhost:8080/health | grep -q "healthy"; then
        success "Health check OK"
    else
        warning "Health check falló"
    fi
    
    if curl -s http://localhost:8080/hello | grep -q "Hola"; then
        success "Hello endpoint OK"
    else
        warning "Hello endpoint falló"
    fi
else
    error "Error al iniciar la aplicación"
fi

# Mostrar información final
log "=== CONFIGURACIÓN COMPLETADA ==="
log "Instancia: $INSTANCE_ID"
log "Entorno: $ENVIRONMENT"
log "Puerto: $APP_PORT"
log "Imagen: $APP_IMAGE"
log "Directorio: /opt/vmss-app"
log "Servicio: vmss-app.service"
log "Monitoreo: /opt/vmss-app/monitor.sh"
log "Logs: /var/log/vmss-app/"
log "================================="

success "Configuración de VMSS completada exitosamente!"
