# Variables de configuración para VMSS

# Configuración básica
variable "project_name" {
  description = "Nombre del proyecto"
  type        = string
  default     = "vmss-app"
}

variable "environment" {
  description = "Entorno de despliegue (dev, staging, prod)"
  type        = string
  default     = "prod"
  
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "El entorno debe ser dev, staging o prod."
  }
}

variable "location" {
  description = "Región de Azure donde desplegar los recursos"
  type        = string
  default     = "West Europe"
}

# Configuración de VMSS
variable "vm_sku" {
  description = "SKU de las máquinas virtuales"
  type        = string
  default     = "Standard_B2s"
  
  validation {
    condition     = can(regex("^Standard_", var.vm_sku))
    error_message = "El SKU debe ser una máquina virtual estándar de Azure."
  }
}

variable "min_instances" {
  description = "Número mínimo de instancias"
  type        = number
  default     = 1
  
  validation {
    condition     = var.min_instances >= 1
    error_message = "El número mínimo de instancias debe ser al menos 1."
  }
}

variable "max_instances" {
  description = "Número máximo de instancias"
  type        = number
  default     = 10
  
  validation {
    condition     = var.max_instances >= var.min_instances
    error_message = "El número máximo de instancias debe ser mayor o igual al mínimo."
  }
}

# Configuración de autoescalado
variable "cpu_threshold_up" {
  description = "Umbral de CPU para escalar hacia arriba (porcentaje)"
  type        = number
  default     = 70
  
  validation {
    condition     = var.cpu_threshold_up > 0 && var.cpu_threshold_up <= 100
    error_message = "El umbral de CPU debe estar entre 1 y 100."
  }
}

variable "cpu_threshold_down" {
  description = "Umbral de CPU para escalar hacia abajo (porcentaje)"
  type        = number
  default     = 30
  
  validation {
    condition     = var.cpu_threshold_down > 0 && var.cpu_threshold_down <= 100
    error_message = "El umbral de CPU debe estar entre 1 y 100."
  }
}

# Configuración de la aplicación
variable "app_image" {
  description = "Imagen Docker de la aplicación"
  type        = string
  default     = "vmss-app:latest"
}

variable "app_port" {
  description = "Puerto de la aplicación"
  type        = number
  default     = 8080
  
  validation {
    condition     = var.app_port > 0 && var.app_port <= 65535
    error_message = "El puerto debe estar entre 1 y 65535."
  }
}

# Configuración de seguridad
variable "admin_username" {
  description = "Nombre de usuario administrador"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "Clave pública SSH para acceso a las VMs"
  type        = string
  default     = ""
}

# Configuración de red
variable "vnet_address_space" {
  description = "Espacio de direcciones de la VNet"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_address_prefix" {
  description = "Prefijo de direcciones de la subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "lb_subnet_prefix" {
  description = "Prefijo de direcciones de la subnet del Load Balancer"
  type        = string
  default     = "10.0.2.0/24"
}

# Configuración de monitoreo
variable "log_retention_days" {
  description = "Días de retención de logs"
  type        = number
  default     = 30
  
  validation {
    condition     = var.log_retention_days >= 1 && var.log_retention_days <= 730
    error_message = "Los días de retención deben estar entre 1 y 730."
  }
}

# Configuración de Container Registry
variable "create_acr" {
  description = "Crear Azure Container Registry"
  type        = bool
  default     = false
}

variable "acr_sku" {
  description = "SKU del Container Registry"
  type        = string
  default     = "Basic"
  
  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.acr_sku)
    error_message = "El SKU del ACR debe ser Basic, Standard o Premium."
  }
}

# Configuración de almacenamiento
variable "storage_account_tier" {
  description = "Nivel del Storage Account"
  type        = string
  default     = "Standard"
  
  validation {
    condition     = contains(["Standard", "Premium"], var.storage_account_tier)
    error_message = "El nivel del Storage Account debe ser Standard o Premium."
  }
}

variable "storage_replication_type" {
  description = "Tipo de replicación del Storage Account"
  type        = string
  default     = "LRS"
  
  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.storage_replication_type)
    error_message = "El tipo de replicación debe ser LRS, GRS, RAGRS, ZRS, GZRS o RAGZRS."
  }
}

# Configuración de Load Balancer
variable "lb_sku" {
  description = "SKU del Load Balancer"
  type        = string
  default     = "Standard"
  
  validation {
    condition     = contains(["Basic", "Standard"], var.lb_sku)
    error_message = "El SKU del Load Balancer debe ser Basic o Standard."
  }
}

variable "lb_health_probe_path" {
  description = "Ruta del health probe"
  type        = string
  default     = "/health"
}

variable "lb_health_probe_interval" {
  description = "Intervalo del health probe en segundos"
  type        = number
  default     = 5
  
  validation {
    condition     = var.lb_health_probe_interval >= 5 && var.lb_health_probe_interval <= 300
    error_message = "El intervalo del health probe debe estar entre 5 y 300 segundos."
  }
}

variable "lb_health_probe_timeout" {
  description = "Timeout del health probe en segundos"
  type        = number
  default     = 2
  
  validation {
    condition     = var.lb_health_probe_timeout >= 1 && var.lb_health_probe_timeout <= 30
    error_message = "El timeout del health probe debe estar entre 1 y 30 segundos."
  }
}

# Configuración de tags
variable "additional_tags" {
  description = "Tags adicionales para los recursos"
  type        = map(string)
  default     = {}
}

# Configuración de backup
variable "enable_backup" {
  description = "Habilitar backup automático"
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Días de retención del backup"
  type        = number
  default     = 7
  
  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 9999
    error_message = "Los días de retención del backup deben estar entre 1 y 9999."
  }
}

# Configuración de alertas
variable "enable_alerts" {
  description = "Habilitar alertas de monitoreo"
  type        = bool
  default     = true
}

variable "alert_email" {
  description = "Email para alertas"
  type        = string
  default     = ""
}

# Configuración de DNS
variable "dns_name" {
  description = "Nombre DNS para el Load Balancer"
  type        = string
  default     = ""
}

variable "domain_name" {
  description = "Dominio para el Load Balancer"
  type        = string
  default     = ""
}
