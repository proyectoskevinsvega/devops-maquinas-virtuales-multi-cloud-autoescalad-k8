# Makefile para VMSS
# Este Makefile automatiza las tareas comunes del proyecto

.PHONY: help build deploy verify scale clean test

# Variables
PROJECT_NAME = vmss-app
ENVIRONMENT = prod
LOCATION = West Europe

# Colores
BLUE = \033[0;34m
GREEN = \033[0;32m
YELLOW = \033[1;33m
RED = \033[0;31m
NC = \033[0m # No Color

# Función para logging
define log
	@echo -e "$(BLUE)[$(shell date +'%Y-%m-%d %H:%M:%S')]$(NC) $1"
endef

define success
	@echo -e "$(GREEN)[$(shell date +'%Y-%m-%d %H:%M:%S')] ✅ $1$(NC)"
endef

define warning
	@echo -e "$(YELLOW)[$(shell date +'%Y-%m-%d %H:%M:%S')] ⚠️  $1$(NC)"
endef

define error
	@echo -e "$(RED)[$(shell date +'%Y-%m-%d %H:%M:%S')] ❌ $1$(NC)"
	@exit 1
endef

# Ayuda
help:
	@echo "Comandos disponibles:"
	@echo ""
	@echo "  build          - Construir imagen Docker"
	@echo "  deploy         - Desplegar infraestructura completa"
	@echo "  verify         - Verificar despliegue"
	@echo "  scale-up [N]    - Escalar hacia arriba a N instancias"
	@echo "  scale-down [N]  - Escalar hacia abajo a N instancias"
	@echo "  test-load      - Probar carga para autoescalado"
	@echo "  monitor        - Monitorear autoescalado"
	@echo "  status          - Mostrar estado del VMSS"
	@echo "  logs            - Ver logs de la aplicación"
	@echo "  clean           - Limpiar recursos"
	@echo "  help            - Mostrar esta ayuda"
	@echo ""
	@echo "Ejemplos:"
	@echo "  make deploy"
	@echo "  make scale-up 5"
	@echo "  make test-load"
	@echo "  make monitor"

# Construir imagen Docker
build:
	$(call log,"Construyendo imagen Docker...")
	cd app && docker build -t $(PROJECT_NAME):latest .
	$(call success,"Imagen Docker construida")

# Desplegar infraestructura
deploy:
	$(call log,"Desplegando infraestructura...")
	./scripts/deploy.sh deploy
	$(call success,"Despliegue completado")

# Verificar despliegue
verify:
	$(call log,"Verificando despliegue...")
	./scripts/verify.sh all
	$(call success,"Verificación completada")

# Escalar hacia arriba
scale-up:
	$(call log,"Escalando hacia arriba...")
	./scripts/scale.sh scale-up $(N)
	$(call success,"Escalado completado")

# Escalar hacia abajo
scale-down:
	$(call log,"Escalando hacia abajo...")
	./scripts/scale.sh scale-down $(N)
	$(call success,"Escalado completado")

# Probar carga
test-load:
	$(call log,"Probando carga...")
	./scripts/scale.sh test-load
	$(call success,"Prueba de carga completada")

# Monitorear autoescalado
monitor:
	$(call log,"Monitoreando autoescalado...")
	./scripts/scale.sh monitor

# Mostrar estado
status:
	$(call log,"Mostrando estado...")
	./scripts/scale.sh status

# Ver logs
logs:
	$(call log,"Mostrando logs...")
	cd infra && terraform output -raw load_balancer_public_ip | xargs -I {} curl -s http://{}/info

# Limpiar recursos
clean:
	$(call log,"Limpiando recursos...")
	./scripts/deploy.sh destroy
	$(call success,"Limpieza completada")

# Crear imagen base
create-image:
	$(call log,"Creando imagen base...")
	./scripts/create-base-image.sh create
	$(call success,"Imagen base creada")

# Limpiar imagen base
clean-image:
	$(call log,"Limpiando imagen base...")
	./scripts/create-base-image.sh cleanup
	$(call success,"Imagen base limpiada")

# Listar imágenes
list-images:
	$(call log,"Listando imágenes...")
	./scripts/create-base-image.sh list

# Configurar variables
config:
	$(call log,"Configurando variables...")
	cp infra/terraform.tfvars.example infra/terraform.tfvars
	$(call warning,"Por favor, edita infra/terraform.tfvars con tus valores")

# Inicializar Terraform
init:
	$(call log,"Inicializando Terraform...")
	cd infra && terraform init
	$(call success,"Terraform inicializado")

# Planificar despliegue
plan:
	$(call log,"Planificando despliegue...")
	cd infra && terraform plan
	$(call success,"Planificación completada")

# Aplicar cambios
apply:
	$(call log,"Aplicando cambios...")
	cd infra && terraform apply
	$(call success,"Cambios aplicados")

# Mostrar outputs
output:
	$(call log,"Mostrando outputs...")
	cd infra && terraform output

# Destruir infraestructura
destroy:
	$(call log,"Destruyendo infraestructura...")
	cd infra && terraform destroy
	$(call success,"Infraestructura destruida")

# Verificar prerrequisitos
check:
	$(call log,"Verificando prerrequisitos...")
	@command -v az >/dev/null 2>&1 || { $(call error,"Azure CLI no está instalado"); }
	@command -v terraform >/dev/null 2>&1 || { $(call error,"Terraform no está instalado"); }
	@command -v docker >/dev/null 2>&1 || { $(call error,"Docker no está instalado"); }
	@az account show >/dev/null 2>&1 || { $(call error,"No estás logueado en Azure"); }
	$(call success,"Prerrequisitos verificados")

# Instalar prerrequisitos
install:
	$(call log,"Instalando prerrequisitos...")
	@echo "Instalando Azure CLI..."
	curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
	@echo "Instalando Terraform..."
	wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
	echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
	sudo apt update && sudo apt install terraform
	@echo "Instalando Docker..."
	curl -fsSL https://get.docker.com -o get-docker.sh
	sudo sh get-docker.sh
	$(call success,"Prerrequisitos instalados")

# Configurar Azure
setup-azure:
	$(call log,"Configurando Azure...")
	az login
	az account set --subscription "TU-SUBSCRIPTION-ID"
	$(call success,"Azure configurado")

# Probar aplicación
test-app:
	$(call log,"Probando aplicación...")
	cd infra && terraform output -raw load_balancer_public_ip | xargs -I {} sh -c 'curl -s http://{}/health && echo "Health check: OK"'
	cd infra && terraform output -raw load_balancer_public_ip | xargs -I {} sh -c 'curl -s http://{}/hello && echo "Hello endpoint: OK"'
	cd infra && terraform output -raw load_balancer_public_ip | xargs -I {} sh -c 'curl -s http://{}/info && echo "Info endpoint: OK"'
	$(call success,"Aplicación probada")

# Generar documentación
docs:
	$(call log,"Generando documentación...")
	@echo "Documentación disponible en README.md"
	$(call success,"Documentación generada")

# Comando por defecto
.DEFAULT_GOAL := help
