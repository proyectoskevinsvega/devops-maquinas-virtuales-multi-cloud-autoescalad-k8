#!/bin/bash

# Script de verificación para VMSS
# Este script verifica que el VMSS esté funcionando correctamente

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

# Función para mostrar ayuda
show_help() {
    echo "Uso: $0 [OPCIÓN]"
    echo ""
    echo "Opciones:"
    echo "  all         - Verificar todo"
    echo "  infrastructure - Verificar infraestructura"
    echo "  vmss        - Verificar VMSS"
    echo "  loadbalancer - Verificar Load Balancer"
    echo "  application - Verificar aplicación"
    echo "  health      - Verificar health checks"
    echo "  metrics     - Verificar métricas"
    echo "  help        - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 all"
    echo "  $0 vmss"
    echo "  $0 application"
}

# Obtener información del despliegue
get_deployment_info() {
    log "Obteniendo información del despliegue..."
    
    cd infra
    
    # Obtener información básica
    VMSS_NAME=$(terraform output -raw vmss_name 2>/dev/null || echo "")
    RESOURCE_GROUP=$(terraform output -raw resource_group_name 2>/dev/null || echo "")
    LB_IP=$(terraform output -raw load_balancer_public_ip 2>/dev/null || echo "")
    LB_FQDN=$(terraform output -raw load_balancer_fqdn 2>/dev/null || echo "")
    
    cd ..
    
    if [ -z "$VMSS_NAME" ] || [ -z "$RESOURCE_GROUP" ]; then
        error "No se pudo obtener información del despliegue. Asegúrate de que esté desplegado."
    fi
    
    log "VMSS: $VMSS_NAME"
    log "Resource Group: $RESOURCE_GROUP"
    log "Load Balancer IP: $LB_IP"
    log "Load Balancer FQDN: $LB_FQDN"
}

# Verificar infraestructura
verify_infrastructure() {
    log "Verificando infraestructura..."
    
    get_deployment_info
    
    # Verificar que el VMSS existe
    if az vmss show --name $VMSS_NAME --resource-group $RESOURCE_GROUP &> /dev/null; then
        success "VMSS existe"
    else
        error "VMSS no existe"
    fi
    
    # Verificar que el Load Balancer existe
    if az network lb show --name "${VMSS_NAME}-lb" --resource-group $RESOURCE_GROUP &> /dev/null; then
        success "Load Balancer existe"
    else
        error "Load Balancer no existe"
    fi
    
    # Verificar que la IP pública existe
    if az network public-ip show --name "${VMSS_NAME}-lb-pip" --resource-group $RESOURCE_GROUP &> /dev/null; then
        success "IP pública existe"
    else
        error "IP pública no existe"
    fi
    
    success "Infraestructura verificada"
}

# Verificar VMSS
verify_vmss() {
    log "Verificando VMSS..."
    
    get_deployment_info
    
    # Verificar estado del VMSS
    PROVISIONING_STATE=$(az vmss show --name $VMSS_NAME --resource-group $RESOURCE_GROUP --query provisioningState -o tsv)
    if [ "$PROVISIONING_STATE" = "Succeeded" ]; then
        success "VMSS está en estado correcto"
    else
        error "VMSS no está en estado correcto: $PROVISIONING_STATE"
    fi
    
    # Verificar instancias
    INSTANCES=$(az vmss list-instances --name $VMSS_NAME --resource-group $RESOURCE_GROUP --query "[].{name:name,instanceId:instanceId,provisioningState:provisioningState,powerState:powerState}" -o table)
    echo "$INSTANCES"
    
    # Contar instancias por estado
    RUNNING=$(echo "$INSTANCES" | grep -c "VM running" || echo "0")
    TOTAL=$(echo "$INSTANCES" | wc -l)
    
    log "Total de instancias: $TOTAL"
    log "Instancias corriendo: $RUNNING"
    
    if [ $RUNNING -gt 0 ]; then
        success "Hay instancias corriendo"
    else
        warning "No hay instancias corriendo"
    fi
    
    success "VMSS verificado"
}

# Verificar Load Balancer
verify_loadbalancer() {
    log "Verificando Load Balancer..."
    
    get_deployment_info
    
    # Verificar estado del Load Balancer
    LB_STATE=$(az network lb show --name "${VMSS_NAME}-lb" --resource-group $RESOURCE_GROUP --query provisioningState -o tsv)
    if [ "$LB_STATE" = "Succeeded" ]; then
        success "Load Balancer está en estado correcto"
    else
        error "Load Balancer no está en estado correcto: $LB_STATE"
    fi
    
    # Verificar health probe
    PROBE_STATE=$(az network lb probe show --name "http-probe" --lb-name "${VMSS_NAME}-lb" --resource-group $RESOURCE_GROUP --query provisioningState -o tsv)
    if [ "$PROBE_STATE" = "Succeeded" ]; then
        success "Health probe está configurado"
    else
        error "Health probe no está configurado"
    fi
    
    # Verificar regla de balanceo
    RULE_STATE=$(az network lb rule show --name "http-rule" --lb-name "${VMSS_NAME}-lb" --resource-group $RESOURCE_GROUP --query provisioningState -o tsv)
    if [ "$RULE_STATE" = "Succeeded" ]; then
        success "Regla de balanceo está configurada"
    else
        error "Regla de balanceo no está configurada"
    fi
    
    success "Load Balancer verificado"
}

# Verificar aplicación
verify_application() {
    log "Verificando aplicación..."
    
    get_deployment_info
    
    if [ -z "$LB_IP" ]; then
        error "No se pudo obtener IP del Load Balancer"
    fi
    
    # Esperar a que esté disponible
    log "Esperando a que la aplicación esté disponible..."
    for i in {1..30}; do
        if curl -s "http://$LB_IP/health" | grep -q "healthy"; then
            success "Aplicación está disponible"
            break
        fi
        sleep 10
    done
    
    # Probar endpoints
    log "Probando endpoints..."
    
    # Health check
    if curl -s "http://$LB_IP/health" | grep -q "healthy"; then
        success "Health check: OK"
    else
        warning "Health check: Falló"
    fi
    
    # Hello endpoint
    if curl -s "http://$LB_IP/hello" | grep -q "Hola"; then
        success "Hello endpoint: OK"
    else
        warning "Hello endpoint: Falló"
    fi
    
    # Info endpoint
    if curl -s "http://$LB_IP/info" | grep -q "hostname"; then
        success "Info endpoint: OK"
    else
        warning "Info endpoint: Falló"
    fi
    
    # Load endpoint
    if curl -s "http://$LB_IP/load" | grep -q "Procesando"; then
        success "Load endpoint: OK"
    else
        warning "Load endpoint: Falló"
    fi
    
    success "Aplicación verificada"
}

# Verificar health checks
verify_health() {
    log "Verificando health checks..."
    
    get_deployment_info
    
    if [ -z "$LB_IP" ]; then
        error "No se pudo obtener IP del Load Balancer"
    fi
    
    # Probar health check múltiples veces
    HEALTH_COUNT=0
    TOTAL_CHECKS=5
    
    for i in {1..$TOTAL_CHECKS}; do
        if curl -s "http://$LB_IP/health" | grep -q "healthy"; then
            HEALTH_COUNT=$((HEALTH_COUNT + 1))
        fi
        sleep 2
    done
    
    log "Health checks exitosos: $HEALTH_COUNT/$TOTAL_CHECKS"
    
    if [ $HEALTH_COUNT -eq $TOTAL_CHECKS ]; then
        success "Todos los health checks pasaron"
    elif [ $HEALTH_COUNT -gt $((TOTAL_CHECKS / 2)) ]; then
        warning "Algunos health checks fallaron"
    else
        error "La mayoría de health checks fallaron"
    fi
    
    success "Health checks verificados"
}

# Verificar métricas
verify_metrics() {
    log "Verificando métricas..."
    
    get_deployment_info
    
    # Verificar métricas de CPU
    CPU_METRIC=$(az monitor metrics list --resource $VMSS_NAME --metric "Percentage CPU" --interval PT1M --start-time $(date -u -d '1 minute ago' +%Y-%m-%dT%H:%M:%SZ) --end-time $(date -u +%Y-%m-%dT%H:%M:%SZ) --query "value[0].timeseries[0].data[-1].average" -o tsv 2>/dev/null || echo "No disponible")
    
    if [ "$CPU_METRIC" != "No disponible" ]; then
        success "Métricas de CPU disponibles: ${CPU_METRIC}%"
    else
        warning "Métricas de CPU no disponibles"
    fi
    
    # Verificar métricas de red
    NETWORK_METRIC=$(az monitor metrics list --resource $VMSS_NAME --metric "Network In" --interval PT1M --start-time $(date -u -d '1 minute ago' +%Y-%m-%dT%H:%M:%SZ) --end-time $(date -u +%Y-%m-%dT%H:%M:%SZ) --query "value[0].timeseries[0].data[-1].average" -o tsv 2>/dev/null || echo "No disponible")
    
    if [ "$NETWORK_METRIC" != "No disponible" ]; then
        success "Métricas de red disponibles"
    else
        warning "Métricas de red no disponibles"
    fi
    
    success "Métricas verificadas"
}

# Verificar todo
verify_all() {
    log "Verificando todo..."
    
    verify_infrastructure
    verify_vmss
    verify_loadbalancer
    verify_application
    verify_health
    verify_metrics
    
    success "Verificación completa"
}

# Función principal
main() {
    local action=${1:-"all"}
    
    case $action in
        "all")
            verify_all
            ;;
        "infrastructure")
            verify_infrastructure
            ;;
        "vmss")
            verify_vmss
            ;;
        "loadbalancer")
            verify_loadbalancer
            ;;
        "application")
            verify_application
            ;;
        "health")
            verify_health
            ;;
        "metrics")
            verify_metrics
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            error "Opción no válida: $action"
            show_help
            exit 1
            ;;
    esac
}

# Ejecutar función principal
main "$@"
