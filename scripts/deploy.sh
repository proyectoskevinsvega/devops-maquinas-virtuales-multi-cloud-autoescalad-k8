#!/bin/bash

# Script de despliegue para VMSS
# Este script despliega la infraestructura completa de VMSS en Azure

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
    echo "  deploy     - Desplegar infraestructura completa"
    echo "  destroy    - Destruir infraestructura"
    echo "  plan       - Planificar despliegue"
    echo "  apply      - Aplicar cambios"
    echo "  output     - Mostrar outputs"
    echo "  status     - Mostrar estado"
    echo "  help       - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 deploy"
    echo "  $0 destroy"
    echo "  $0 plan"
    echo "  $0 output"
}

# Verificar prerrequisitos
check_prerequisites() {
    log "Verificando prerrequisitos..."
    
    # Verificar Azure CLI
    if ! command -v az &> /dev/null; then
        error "Azure CLI no está instalado. Instálalo desde: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    fi
    
    # Verificar Terraform
    if ! command -v terraform &> /dev/null; then
        error "Terraform no está instalado. Instálalo desde: https://www.terraform.io/downloads.html"
    fi
    
    # Verificar Docker
    if ! command -v docker &> /dev/null; then
        error "Docker no está instalado. Instálalo desde: https://docs.docker.com/get-docker/"
    fi
    
    # Verificar login de Azure
    if ! az account show &> /dev/null; then
        error "No estás logueado en Azure. Ejecuta: az login"
    fi
    
    success "Prerrequisitos verificados"
}

# Configurar Azure
setup_azure() {
    log "Configurando Azure..."
    
    # Obtener información de la suscripción
    SUBSCRIPTION_ID=$(az account show --query id -o tsv)
    SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
    
    log "Suscripción: $SUBSCRIPTION_NAME ($SUBSCRIPTION_ID)"
    
    # Verificar que el archivo de variables existe
    if [ ! -f "infra/terraform.tfvars" ]; then
        warning "Archivo terraform.tfvars no encontrado"
        log "Copiando archivo de ejemplo..."
        cp infra/terraform.tfvars.example infra/terraform.tfvars
        warning "Por favor, edita infra/terraform.tfvars con tus valores"
        exit 1
    fi
    
    success "Azure configurado"
}

# Construir imagen Docker
build_docker_image() {
    log "Construyendo imagen Docker..."
    
    # Ir al directorio de la aplicación
    cd app
    
    # Construir imagen
    docker build -t vmss-app:latest .
    
    # Etiquetar para Azure Container Registry si está configurado
    if [ -n "$ACR_NAME" ]; then
        log "Etiquetando imagen para ACR..."
        docker tag vmss-app:latest $ACR_NAME.azurecr.io/vmss-app:latest
    fi
    
    # Volver al directorio raíz
    cd ..
    
    success "Imagen Docker construida"
}

# Inicializar Terraform
init_terraform() {
    log "Inicializando Terraform..."
    
    cd infra
    
    # Inicializar Terraform
    terraform init
    
    # Validar configuración
    terraform validate
    
    cd ..
    
    success "Terraform inicializado"
}

# Planificar despliegue
plan_terraform() {
    log "Planificando despliegue..."
    
    cd infra
    
    # Planificar
    terraform plan -out=tfplan
    
    cd ..
    
    success "Planificación completada"
}

# Aplicar despliegue
apply_terraform() {
    log "Aplicando despliegue..."
    
    cd infra
    
    # Aplicar
    terraform apply -auto-approve
    
    cd ..
    
    success "Despliegue aplicado"
}

# Mostrar outputs
show_outputs() {
    log "Mostrando outputs..."
    
    cd infra
    
    # Mostrar outputs
    terraform output
    
    cd ..
    
    success "Outputs mostrados"
}

# Verificar despliegue
verify_deployment() {
    log "Verificando despliegue..."
    
    cd infra
    
    # Obtener IP del Load Balancer
    LB_IP=$(terraform output -raw load_balancer_public_ip 2>/dev/null || echo "")
    
    if [ -n "$LB_IP" ]; then
        log "IP del Load Balancer: $LB_IP"
        
        # Esperar a que esté disponible
        log "Esperando a que el Load Balancer esté disponible..."
        for i in {1..30}; do
            if curl -s "http://$LB_IP/health" | grep -q "healthy"; then
                success "Load Balancer está disponible"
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
        
    else
        warning "No se pudo obtener IP del Load Balancer"
    fi
    
    cd ..
    
    success "Verificación completada"
}

# Mostrar estado
show_status() {
    log "Mostrando estado..."
    
    cd infra
    
    # Mostrar estado de Terraform
    terraform show
    
    # Mostrar outputs
    echo ""
    log "Outputs:"
    terraform output
    
    cd ..
    
    success "Estado mostrado"
}

# Destruir infraestructura
destroy_infrastructure() {
    log "Destruyendo infraestructura..."
    
    cd infra
    
    # Confirmar destrucción
    read -p "¿Estás seguro de que quieres destruir la infraestructura? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        terraform destroy -auto-approve
        success "Infraestructura destruida"
    else
        log "Destrucción cancelada"
    fi
    
    cd ..
}

# Función principal
main() {
    local action=${1:-"deploy"}
    
    case $action in
        "deploy")
            log "Iniciando despliegue completo de VMSS..."
            check_prerequisites
            setup_azure
            build_docker_image
            init_terraform
            plan_terraform
            apply_terraform
            verify_deployment
            show_outputs
            success "Despliegue completado exitosamente!"
            ;;
        "destroy")
            log "Iniciando destrucción de infraestructura..."
            check_prerequisites
            destroy_infrastructure
            success "Destrucción completada"
            ;;
        "plan")
            log "Planificando despliegue..."
            check_prerequisites
            setup_azure
            init_terraform
            plan_terraform
            success "Planificación completada"
            ;;
        "apply")
            log "Aplicando cambios..."
            check_prerequisites
            setup_azure
            init_terraform
            apply_terraform
            verify_deployment
            success "Cambios aplicados"
            ;;
        "output")
            log "Mostrando outputs..."
            show_outputs
            ;;
        "status")
            log "Mostrando estado..."
            show_status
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
