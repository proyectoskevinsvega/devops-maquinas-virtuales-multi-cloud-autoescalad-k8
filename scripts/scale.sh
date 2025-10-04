#!/bin/bash

# Script de escalado para VMSS
# Este script permite escalar manualmente el VMSS y probar el autoescalado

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
    echo "Uso: $0 [OPCIÓN] [VALOR]"
    echo ""
    echo "Opciones:"
    echo "  scale-up [N]     - Escalar hacia arriba a N instancias"
    echo "  scale-down [N]    - Escalar hacia abajo a N instancias"
    echo "  set [N]          - Establecer número de instancias a N"
    echo "  status           - Mostrar estado del VMSS"
    echo "  instances        - Listar instancias"
    echo "  test-load        - Probar carga para activar autoescalado"
    echo "  monitor          - Monitorear autoescalado en tiempo real"
    echo "  help             - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 scale-up 5"
    echo "  $0 scale-down 2"
    echo "  $0 set 3"
    echo "  $0 status"
    echo "  $0 test-load"
    echo "  $0 monitor"
}

# Obtener información del VMSS
get_vmss_info() {
    log "Obteniendo información del VMSS..."
    
    # Obtener nombre del VMSS desde Terraform
    cd infra
    VMSS_NAME=$(terraform output -raw vmss_name 2>/dev/null || echo "")
    RESOURCE_GROUP=$(terraform output -raw resource_group_name 2>/dev/null || echo "")
    cd ..
    
    if [ -z "$VMSS_NAME" ] || [ -z "$RESOURCE_GROUP" ]; then
        error "No se pudo obtener información del VMSS. Asegúrate de que esté desplegado."
    fi
    
    log "VMSS: $VMSS_NAME"
    log "Resource Group: $RESOURCE_GROUP"
}

# Escalar VMSS
scale_vmss() {
    local action=$1
    local instances=$2
    
    get_vmss_info
    
    case $action in
        "scale-up")
            log "Escalando hacia arriba a $instances instancias..."
            az vmss scale --name $VMSS_NAME --resource-group $RESOURCE_GROUP --new-capacity $instances
            ;;
        "scale-down")
            log "Escalando hacia abajo a $instances instancias..."
            az vmss scale --name $VMSS_NAME --resource-group $RESOURCE_GROUP --new-capacity $instances
            ;;
        "set")
            log "Estableciendo número de instancias a $instances..."
            az vmss scale --name $VMSS_NAME --resource-group $RESOURCE_GROUP --new-capacity $instances
            ;;
        *)
            error "Acción no válida: $action"
            ;;
    esac
    
    success "Escalado completado"
}

# Mostrar estado del VMSS
show_status() {
    get_vmss_info
    
    log "Mostrando estado del VMSS..."
    
    # Mostrar información general
    az vmss show --name $VMSS_NAME --resource-group $RESOURCE_GROUP --query "{name:name,sku:sku,instances:sku.capacity,provisioningState:provisioningState}" -o table
    
    # Mostrar instancias
    echo ""
    log "Instancias:"
    az vmss list-instances --name $VMSS_NAME --resource-group $RESOURCE_GROUP --query "[].{name:name,instanceId:instanceId,provisioningState:provisioningState,powerState:powerState}" -o table
    
    # Mostrar métricas de CPU
    echo ""
    log "Métricas de CPU (últimos 5 minutos):"
    az monitor metrics list --resource $VMSS_NAME --metric "Percentage CPU" --interval PT1M --start-time $(date -u -d '5 minutes ago' +%Y-%m-%dT%H:%M:%SZ) --end-time $(date -u +%Y-%m-%dT%H:%M:%SZ) --query "value[0].timeseries[0].data[-1].average" -o tsv 2>/dev/null || echo "No disponible"
    
    success "Estado mostrado"
}

# Listar instancias
list_instances() {
    get_vmss_info
    
    log "Listando instancias del VMSS..."
    
    # Obtener lista de instancias
    INSTANCES=$(az vmss list-instances --name $VMSS_NAME --resource-group $RESOURCE_GROUP --query "[].{name:name,instanceId:instanceId,provisioningState:provisioningState,powerState:powerState}" -o table)
    
    echo "$INSTANCES"
    
    # Contar instancias por estado
    RUNNING=$(echo "$INSTANCES" | grep -c "VM running" || echo "0")
    TOTAL=$(echo "$INSTANCES" | wc -l)
    
    log "Total de instancias: $TOTAL"
    log "Instancias corriendo: $RUNNING"
    
    success "Instancias listadas"
}

# Probar carga para activar autoescalado
test_load() {
    get_vmss_info
    
    # Obtener IP del Load Balancer
    cd infra
    LB_IP=$(terraform output -raw load_balancer_public_ip 2>/dev/null || echo "")
    cd ..
    
    if [ -z "$LB_IP" ]; then
        error "No se pudo obtener IP del Load Balancer"
    fi
    
    log "Probando carga en $LB_IP..."
    log "Esto generará carga para activar el autoescalado..."
    
    # Generar carga
    for i in {1..100}; do
        curl -s "http://$LB_IP/load" > /dev/null &
        if [ $((i % 10)) -eq 0 ]; then
            echo "Enviados $i requests..."
        fi
        sleep 0.1
    done
    
    # Esperar un poco
    sleep 5
    
    # Mostrar estado después de la carga
    log "Estado después de la carga:"
    show_status
    
    success "Prueba de carga completada"
}

# Monitorear autoescalado
monitor_autoscaling() {
    get_vmss_info
    
    log "Monitoreando autoescalado en tiempo real..."
    log "Presiona Ctrl+C para detener"
    
    # Función para mostrar estado
    show_status() {
        echo "=== Estado actual ==="
        echo "VMSS: $VMSS_NAME"
        echo "Resource Group: $RESOURCE_GROUP"
        echo "Instancias:"
        az vmss list-instances --name $VMSS_NAME --resource-group $RESOURCE_GROUP --query "[].{name:name,instanceId:instanceId,powerState:powerState}" -o table
        echo ""
        echo "Métricas de CPU:"
        az monitor metrics list --resource $VMSS_NAME --metric "Percentage CPU" --interval PT1M --start-time $(date -u -d '1 minute ago' +%Y-%m-%dT%H:%M:%SZ) --end-time $(date -u +%Y-%m-%dT%H:%M:%SZ) --query "value[0].timeseries[0].data[-1].average" -o tsv 2>/dev/null || echo "No disponible"
        echo ""
        echo "---"
    }
    
    # Capturar Ctrl+C
    trap 'echo ""; success "Monitoreo detenido"; exit 0' INT
    
    # Monitorear cada 30 segundos
    while true; do
        show_status
        sleep 30
    done
}

# Función principal
main() {
    local action=${1:-"help"}
    local value=${2:-""}
    
    case $action in
        "scale-up")
            if [ -z "$value" ]; then
                error "Debes especificar el número de instancias"
            fi
            scale_vmss "scale-up" $value
            ;;
        "scale-down")
            if [ -z "$value" ]; then
                error "Debes especificar el número de instancias"
            fi
            scale_vmss "scale-down" $value
            ;;
        "set")
            if [ -z "$value" ]; then
                error "Debes especificar el número de instancias"
            fi
            scale_vmss "set" $value
            ;;
        "status")
            show_status
            ;;
        "instances")
            list_instances
            ;;
        "test-load")
            test_load
            ;;
        "monitor")
            monitor_autoscaling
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
