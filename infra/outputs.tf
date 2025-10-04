# Outputs para VMSS

# Información del grupo de recursos
output "resource_group_name" {
  description = "Nombre del grupo de recursos"
  value       = azurerm_resource_group.vmss_rg.name
}

output "resource_group_location" {
  description = "Ubicación del grupo de recursos"
  value       = azurerm_resource_group.vmss_rg.location
}

# Información de la red
output "virtual_network_name" {
  description = "Nombre de la red virtual"
  value       = azurerm_virtual_network.vmss_vnet.name
}

output "virtual_network_id" {
  description = "ID de la red virtual"
  value       = azurerm_virtual_network.vmss_vnet.id
}

output "subnet_id" {
  description = "ID de la subnet"
  value       = azurerm_subnet.vmss_subnet.id
}

output "subnet_address_prefix" {
  description = "Prefijo de direcciones de la subnet"
  value       = azurerm_subnet.vmss_subnet.address_prefixes[0]
}

# Información del Load Balancer
output "load_balancer_name" {
  description = "Nombre del Load Balancer"
  value       = azurerm_lb.vmss_lb.name
}

output "load_balancer_id" {
  description = "ID del Load Balancer"
  value       = azurerm_lb.vmss_lb.id
}

output "load_balancer_public_ip" {
  description = "IP pública del Load Balancer"
  value       = azurerm_public_ip.vmss_lb_pip.ip_address
}

output "load_balancer_fqdn" {
  description = "FQDN del Load Balancer"
  value       = azurerm_public_ip.vmss_lb_pip.fqdn
}

# Información del VMSS
output "vmss_name" {
  description = "Nombre del Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.vmss.name
}

output "vmss_id" {
  description = "ID del Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.vmss.id
}

output "vmss_sku" {
  description = "SKU del Virtual Machine Scale Set"
  value       = azurerm_linux_virtual_machine_scale_set.vmss.sku
}

output "vmss_instances" {
  description = "Número de instancias del VMSS"
  value       = azurerm_linux_virtual_machine_scale_set.vmss.instances
}

# Información de autoescalado
output "autoscale_setting_name" {
  description = "Nombre de la configuración de autoescalado"
  value       = azurerm_monitor_autoscale_setting.vmss_autoscale.name
}

output "autoscale_setting_id" {
  description = "ID de la configuración de autoescalado"
  value       = azurerm_monitor_autoscale_setting.vmss_autoscale.id
}

# Información de monitoreo
output "log_analytics_workspace_name" {
  description = "Nombre del workspace de Log Analytics"
  value       = azurerm_log_analytics_workspace.vmss_logs.name
}

output "log_analytics_workspace_id" {
  description = "ID del workspace de Log Analytics"
  value       = azurerm_log_analytics_workspace.vmss_logs.id
}

output "log_analytics_workspace_primary_shared_key" {
  description = "Clave primaria del workspace de Log Analytics"
  value       = azurerm_log_analytics_workspace.vmss_logs.primary_shared_key
  sensitive   = true
}

# Información del Container Registry
output "container_registry_name" {
  description = "Nombre del Container Registry"
  value       = var.create_acr ? azurerm_container_registry.vmss_acr[0].name : null
}

output "container_registry_id" {
  description = "ID del Container Registry"
  value       = var.create_acr ? azurerm_container_registry.vmss_acr[0].id : null
}

output "container_registry_login_server" {
  description = "Servidor de login del Container Registry"
  value       = var.create_acr ? azurerm_container_registry.vmss_acr[0].login_server : null
}

output "container_registry_admin_username" {
  description = "Usuario administrador del Container Registry"
  value       = var.create_acr ? azurerm_container_registry.vmss_acr[0].admin_username : null
  sensitive   = true
}

output "container_registry_admin_password" {
  description = "Contraseña del administrador del Container Registry"
  value       = var.create_acr ? azurerm_container_registry.vmss_acr[0].admin_password : null
  sensitive   = true
}

# Información de almacenamiento
output "storage_account_name" {
  description = "Nombre del Storage Account"
  value       = azurerm_storage_account.vmss_storage.name
}

output "storage_account_id" {
  description = "ID del Storage Account"
  value       = azurerm_storage_account.vmss_storage.id
}

output "storage_account_primary_access_key" {
  description = "Clave de acceso primaria del Storage Account"
  value       = azurerm_storage_account.vmss_storage.primary_access_key
  sensitive   = true
}

output "storage_account_primary_connection_string" {
  description = "Cadena de conexión primaria del Storage Account"
  value       = azurerm_storage_account.vmss_storage.primary_connection_string
  sensitive   = true
}

# Información de seguridad
output "network_security_group_name" {
  description = "Nombre del Network Security Group"
  value       = azurerm_network_security_group.vmss_nsg.name
}

output "network_security_group_id" {
  description = "ID del Network Security Group"
  value       = azurerm_network_security_group.vmss_nsg.id
}

# URLs de acceso
output "application_url" {
  description = "URL de acceso a la aplicación"
  value       = "http://${azurerm_public_ip.vmss_lb_pip.ip_address}"
}

output "application_url_fqdn" {
  description = "URL de acceso a la aplicación con FQDN"
  value       = "http://${azurerm_public_ip.vmss_lb_pip.fqdn}"
}

# Información de configuración
output "configuration_summary" {
  description = "Resumen de la configuración"
  value = {
    project_name     = var.project_name
    environment      = var.environment
    location         = var.location
    vm_sku          = var.vm_sku
    min_instances   = var.min_instances
    max_instances   = var.max_instances
    cpu_threshold_up = var.cpu_threshold_up
    cpu_threshold_down = var.cpu_threshold_down
    app_image       = var.app_image
    app_port        = var.app_port
  }
}

# Comandos útiles
output "useful_commands" {
  description = "Comandos útiles para gestionar el VMSS"
  value = {
    scale_up = "az vmss scale --name ${azurerm_linux_virtual_machine_scale_set.vmss.name} --resource-group ${azurerm_resource_group.vmss_rg.name} --new-capacity 5"
    scale_down = "az vmss scale --name ${azurerm_linux_virtual_machine_scale_set.vmss.name} --resource-group ${azurerm_resource_group.vmss_rg.name} --new-capacity 2"
    get_instances = "az vmss list-instances --name ${azurerm_linux_virtual_machine_scale_set.vmss.name} --resource-group ${azurerm_resource_group.vmss_rg.name}"
    get_status = "az vmss show --name ${azurerm_linux_virtual_machine_scale_set.vmss.name} --resource-group ${azurerm_resource_group.vmss_rg.name}"
    test_health = "curl http://${azurerm_public_ip.vmss_lb_pip.ip_address}/health"
    test_app = "curl http://${azurerm_public_ip.vmss_lb_pip.ip_address}/hello"
  }
}
