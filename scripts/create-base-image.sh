#!/bin/bash

# Script para crear imagen base personalizada de VMSS
# Este script crea una VM temporal, la configura y la convierte en imagen personalizada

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
    echo "  create      - Crear imagen base personalizada"
    echo "  cleanup     - Limpiar recursos temporales"
    echo "  list        - Listar imágenes disponibles"
    echo "  help        - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 create"
    echo "  $0 cleanup"
    echo "  $0 list"
}

# Variables de configuración
TEMP_VM_NAME="vmss-base-image-temp"
TEMP_RG_NAME="vmss-base-image-rg"
BASE_IMAGE_NAME="vmss-base-image"
BASE_IMAGE_VERSION="1.0.0"
LOCATION="West Europe"
VM_SIZE="Standard_B2s"
ADMIN_USERNAME="azureuser"

# Verificar prerrequisitos
check_prerequisites() {
    log "Verificando prerrequisitos..."
    
    # Verificar Azure CLI
    if ! command -v az &> /dev/null; then
        error "Azure CLI no está instalado"
    fi
    
    # Verificar login de Azure
    if ! az account show &> /dev/null; then
        error "No estás logueado en Azure. Ejecuta: az login"
    fi
    
    # Verificar Docker
    if ! command -v docker &> /dev/null; then
        error "Docker no está instalado"
    fi
    
    success "Prerrequisitos verificados"
}

# Crear grupo de recursos temporal
create_temp_resource_group() {
    log "Creando grupo de recursos temporal..."
    
    if az group show --name $TEMP_RG_NAME &> /dev/null; then
        log "Grupo de recursos temporal ya existe"
    else
        az group create --name $TEMP_RG_NAME --location "$LOCATION"
        success "Grupo de recursos temporal creado"
    fi
}

# Crear VM temporal
create_temp_vm() {
    log "Creando VM temporal..."
    
    # Generar clave SSH si no existe
    if [ ! -f ~/.ssh/id_rsa.pub ]; then
        log "Generando clave SSH..."
        ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""
    fi
    
    # Crear VM temporal
    az vm create \
        --resource-group $TEMP_RG_NAME \
        --name $TEMP_VM_NAME \
        --image "Canonical:0001-com-ubuntu-server-focal:20_04-lts-gen2:latest" \
        --size $VM_SIZE \
        --admin-username $ADMIN_USERNAME \
        --ssh-key-values ~/.ssh/id_rsa.pub \
        --public-ip-sku Standard \
        --storage-sku Premium_LRS \
        --custom-data infra/user-data.sh
    
    success "VM temporal creada"
}

# Configurar VM temporal
configure_temp_vm() {
    log "Configurando VM temporal..."
    
    # Obtener IP pública
    VM_IP=$(az vm show --name $TEMP_VM_NAME --resource-group $TEMP_RG_NAME --query publicIps -o tsv)
    
    log "IP de la VM temporal: $VM_IP"
    
    # Esperar a que esté disponible
    log "Esperando a que la VM esté disponible..."
    for i in {1..30}; do
        if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 $ADMIN_USERNAME@$VM_IP "echo 'VM disponible'" &> /dev/null; then
            success "VM temporal está disponible"
            break
        fi
        sleep 30
    done
    
    # Verificar que Docker esté instalado
    log "Verificando instalación de Docker..."
    if ssh -o StrictHostKeyChecking=no $ADMIN_USERNAME@$VM_IP "docker --version" &> /dev/null; then
        success "Docker está instalado"
    else
        error "Docker no está instalado"
    fi
    
    # Verificar que Docker Compose esté instalado
    log "Verificando instalación de Docker Compose..."
    if ssh -o StrictHostKeyChecking=no $ADMIN_USERNAME@$VM_IP "docker-compose --version" &> /dev/null; then
        success "Docker Compose está instalado"
    else
        error "Docker Compose no está instalado"
    fi
    
    # Verificar que la aplicación esté corriendo
    log "Verificando aplicación..."
    if ssh -o StrictHostKeyChecking=no $ADMIN_USERNAME@$VM_IP "curl -s http://localhost:8080/health | grep -q healthy" &> /dev/null; then
        success "Aplicación está corriendo"
    else
        error "Aplicación no está corriendo"
    fi
    
    success "VM temporal configurada"
}

# Crear imagen personalizada
create_custom_image() {
    log "Creando imagen personalizada..."
    
    # Desasignar la VM
    log "Desasignando VM temporal..."
    az vm deallocate --name $TEMP_VM_NAME --resource-group $TEMP_RG_NAME
    
    # Generalizar la VM
    log "Generalizando VM temporal..."
    az vm generalize --name $TEMP_VM_NAME --resource-group $TEMP_RG_NAME
    
    # Crear imagen personalizada
    log "Creando imagen personalizada..."
    az image create \
        --resource-group $TEMP_RG_NAME \
        --name $BASE_IMAGE_NAME \
        --source $TEMP_VM_NAME \
        --location "$LOCATION" \
        --tags "Environment=Production" "Project=VMSS" "Version=$BASE_IMAGE_VERSION"
    
    success "Imagen personalizada creada"
}

# Limpiar recursos temporales
cleanup_temp_resources() {
    log "Limpiando recursos temporales..."
    
    # Eliminar VM temporal
    if az vm show --name $TEMP_VM_NAME --resource-group $TEMP_RG_NAME &> /dev/null; then
        log "Eliminando VM temporal..."
        az vm delete --name $TEMP_VM_NAME --resource-group $TEMP_RG_NAME --yes
        success "VM temporal eliminada"
    fi
    
    # Eliminar grupo de recursos temporal
    if az group show --name $TEMP_RG_NAME &> /dev/null; then
        log "Eliminando grupo de recursos temporal..."
        az group delete --name $TEMP_RG_NAME --yes
        success "Grupo de recursos temporal eliminado"
    fi
    
    success "Recursos temporales limpiados"
}

# Listar imágenes disponibles
list_images() {
    log "Listando imágenes disponibles..."
    
    # Listar imágenes en el grupo de recursos actual
    az image list --query "[].{name:name,location:location,resourceGroup:resourceGroup,osType:osType,hyperVGeneration:hyperVGeneration}" -o table
    
    success "Imágenes listadas"
}

# Crear imagen base completa
create_base_image() {
    log "Iniciando creación de imagen base personalizada..."
    
    check_prerequisites
    create_temp_resource_group
    create_temp_vm
    configure_temp_vm
    create_custom_image
    
    # Mostrar información de la imagen
    log "Información de la imagen creada:"
    az image show --name $BASE_IMAGE_NAME --resource-group $TEMP_RG_NAME --query "{name:name,location:location,resourceGroup:resourceGroup,osType:osType,hyperVGeneration:hyperVGeneration}" -o table
    
    success "Imagen base personalizada creada exitosamente!"
    log "Nombre: $BASE_IMAGE_NAME"
    log "Versión: $BASE_IMAGE_VERSION"
    log "Ubicación: $LOCATION"
    log "Grupo de recursos: $TEMP_RG_NAME"
}

# Función principal
main() {
    local action=${1:-"create"}
    
    case $action in
        "create")
            create_base_image
            ;;
        "cleanup")
            cleanup_temp_resources
            ;;
        "list")
            list_images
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
