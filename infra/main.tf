# Configuración de Terraform para Virtual Machine Scale Sets (VMSS)
# Este archivo crea la infraestructura completa para VMSS con autoescalado

terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# Configurar el proveedor de Azure
provider "azurerm" {
  features {}
}

# Generar un sufijo aleatorio para nombres únicos
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Grupo de recursos
resource "azurerm_resource_group" "vmss_rg" {
  name     = "${var.project_name}-${var.environment}-rg"
  location = var.location

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# Red virtual
resource "azurerm_virtual_network" "vmss_vnet" {
  name                = "${var.project_name}-${var.environment}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Subnet para VMSS
resource "azurerm_subnet" "vmss_subnet" {
  name                 = "${var.project_name}-${var.environment}-subnet"
  resource_group_name  = azurerm_resource_group.vmss_rg.name
  virtual_network_name = azurerm_virtual_network.vmss_vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Subnet para Load Balancer
resource "azurerm_subnet" "lb_subnet" {
  name                 = "${var.project_name}-${var.environment}-lb-subnet"
  resource_group_name  = azurerm_resource_group.vmss_rg.name
  virtual_network_name = azurerm_virtual_network.vmss_vnet.name
  address_prefixes     = ["10.0.2.0/24"]
}

# IP pública para Load Balancer
resource "azurerm_public_ip" "vmss_lb_pip" {
  name                = "${var.project_name}-${var.environment}-lb-pip"
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name
  allocation_method   = "Static"
  sku                = "Standard"

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Load Balancer
resource "azurerm_lb" "vmss_lb" {
  name                = "${var.project_name}-${var.environment}-lb"
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "PublicIPAddress"
    public_ip_address_id = azurerm_public_ip.vmss_lb_pip.id
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Backend Address Pool
resource "azurerm_lb_backend_address_pool" "vmss_lb_pool" {
  loadbalancer_id = azurerm_lb.vmss_lb.id
  name            = "BackendAddressPool"
}

# Health Probe
resource "azurerm_lb_probe" "vmss_lb_probe" {
  loadbalancer_id     = azurerm_lb.vmss_lb.id
  name                = "http-probe"
  port                = 80
  protocol            = "Http"
  request_path        = "/health"
  interval_in_seconds = 5
  number_of_probes    = 2
}

# Load Balancing Rule
resource "azurerm_lb_rule" "vmss_lb_rule" {
  loadbalancer_id                = azurerm_lb.vmss_lb.id
  name                           = "http-rule"
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "PublicIPAddress"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.vmss_lb_pool.id]
  probe_id                       = azurerm_lb_probe.vmss_lb_probe.id
  load_distribution              = "Default"
  idle_timeout_in_minutes        = 5
}

# Network Security Group
resource "azurerm_network_security_group" "vmss_nsg" {
  name                = "${var.project_name}-${var.environment}-nsg"
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name

  security_rule {
    name                       = "AllowHTTP"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix  = "*"
  }

  security_rule {
    name                       = "AllowHTTPS"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix  = "*"
  }

  security_rule {
    name                       = "AllowSSH"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix  = "*"
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Asociar NSG con la subnet
resource "azurerm_subnet_network_security_group_association" "vmss_nsg_association" {
  subnet_id                 = azurerm_subnet.vmss_subnet.id
  network_security_group_id = azurerm_network_security_group.vmss_nsg.id
}

# User Data Script para VMSS
locals {
  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    app_image = var.app_image
    app_port  = var.app_port
  }))
}

# Virtual Machine Scale Set
resource "azurerm_linux_virtual_machine_scale_set" "vmss" {
  name                = "${var.project_name}-${var.environment}-vmss"
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name
  sku                 = var.vm_sku
  instances           = var.min_instances

  admin_username = var.admin_username
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-focal"
    sku       = "20_04-lts-gen2"
    version   = "latest"
  }

  os_disk {
    storage_account_type = "Premium_LRS"
    caching              = "ReadWrite"
  }

  network_interface {
    name    = "vmss-nic"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = azurerm_subnet.vmss_subnet.id
      load_balancer_backend_address_pool_ids = [azurerm_lb_backend_address_pool.vmss_lb_pool.id]
    }
  }

  # User Data
  custom_data = local.user_data

  # Extension para Docker
  extension {
    name                       = "DockerExtension"
    publisher                  = "Microsoft.Azure.Extensions"
    type                       = "DockerExtension"
    type_handler_version       = "1.0"
    auto_upgrade_minor_version = true
  }

  # Extension para monitoreo
  extension {
    name                       = "OMSExtension"
    publisher                  = "Microsoft.EnterpriseCloud.Monitoring"
    type                       = "OmsAgentForLinux"
    type_handler_version       = "1.0"
    auto_upgrade_minor_version = true
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Auto Scaling Configuration
resource "azurerm_monitor_autoscale_setting" "vmss_autoscale" {
  name                = "${var.project_name}-${var.environment}-autoscale"
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name
  target_resource_id  = azurerm_linux_virtual_machine_scale_set.vmss.id

  profile {
    name = "defaultProfile"

    capacity {
      default = var.min_instances
      minimum = var.min_instances
      maximum = var.max_instances
    }

    # Regla de escalado hacia arriba
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.vmss.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = var.cpu_threshold_up
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }

    # Regla de escalado hacia abajo
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.vmss.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = var.cpu_threshold_down
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "vmss_logs" {
  name                = "${var.project_name}-${var.environment}-logs"
  location            = azurerm_resource_group.vmss_rg.location
  resource_group_name = azurerm_resource_group.vmss_rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Container Registry (opcional)
resource "azurerm_container_registry" "vmss_acr" {
  count               = var.create_acr ? 1 : 0
  name                = "${var.project_name}${random_string.suffix.result}acr"
  resource_group_name  = azurerm_resource_group.vmss_rg.name
  location            = azurerm_resource_group.vmss_rg.location
  sku                 = "Basic"
  admin_enabled       = true

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Storage Account para logs y backups
resource "azurerm_storage_account" "vmss_storage" {
  name                     = "${var.project_name}${random_string.suffix.result}storage"
  resource_group_name      = azurerm_resource_group.vmss_rg.name
  location                 = azurerm_resource_group.vmss_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Blob Container para backups
resource "azurerm_storage_container" "vmss_backups" {
  name                  = "backups"
  storage_account_name   = azurerm_storage_account.vmss_storage.name
  container_access_type = "private"
}
