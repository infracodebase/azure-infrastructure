#####################################
# OUTPUTS
#####################################

# Resource Group Information
output "hub_resource_group" {
  description = "Hub (Platform) resource group information"
  value = {
    name     = azurerm_resource_group.hub.name
    location = azurerm_resource_group.hub.location
    id       = azurerm_resource_group.hub.id
  }
}

output "spoke_resource_group" {
  description = "Spoke (Application) resource group information"
  value = {
    name     = azurerm_resource_group.spoke.name
    location = azurerm_resource_group.spoke.location
    id       = azurerm_resource_group.spoke.id
  }
}

# Networking Information
output "hub_virtual_network" {
  description = "Hub virtual network information"
  value = {
    name         = azurerm_virtual_network.hub.name
    address_space = azurerm_virtual_network.hub.address_space
    id           = azurerm_virtual_network.hub.id
  }
}

output "spoke_virtual_network" {
  description = "Spoke virtual network information"
  value = {
    name         = azurerm_virtual_network.spoke.name
    address_space = azurerm_virtual_network.spoke.address_space
    id           = azurerm_virtual_network.spoke.id
  }
}

# Application Gateway Information
output "application_gateway" {
  description = "Application Gateway information"
  value = {
    name       = azurerm_application_gateway.main.name
    public_ip  = azurerm_public_ip.app_gateway.ip_address
    fqdn       = azurerm_public_ip.app_gateway.fqdn
    backend_pools = azurerm_application_gateway.main.backend_address_pool[*].name
  }
}

# Load Balancer Information
output "internal_load_balancer" {
  description = "Internal load balancer information"
  value = {
    name       = azurerm_lb.backend.name
    private_ip = azurerm_lb.backend.frontend_ip_configuration[0].private_ip_address
    id         = azurerm_lb.backend.id
  }
}

# Virtual Machine Scale Sets Information
output "frontend_vmss" {
  description = "Frontend VMSS information"
  value = {
    name      = azurerm_linux_virtual_machine_scale_set.frontend.name
    instances = azurerm_linux_virtual_machine_scale_set.frontend.instances
    zones     = azurerm_linux_virtual_machine_scale_set.frontend.zones
    sku       = azurerm_linux_virtual_machine_scale_set.frontend.sku
  }
}

output "backend_vmss" {
  description = "Backend VMSS information"
  value = {
    name      = azurerm_linux_virtual_machine_scale_set.backend.name
    instances = azurerm_linux_virtual_machine_scale_set.backend.instances
    zones     = azurerm_linux_virtual_machine_scale_set.backend.zones
    sku       = azurerm_linux_virtual_machine_scale_set.backend.sku
  }
}

# Security Information
output "key_vault" {
  description = "Key Vault information"
  value = {
    name         = azurerm_key_vault.main.name
    vault_uri    = azurerm_key_vault.main.vault_uri
    id           = azurerm_key_vault.main.id
    tenant_id    = azurerm_key_vault.main.tenant_id
  }
  sensitive = true
}

output "firewall" {
  description = "Azure Firewall information"
  value = {
    name       = azurerm_firewall.main.name
    private_ip = azurerm_firewall.main.ip_configuration[0].private_ip_address
    public_ip  = azurerm_public_ip.firewall.ip_address
  }
}

output "bastion_host" {
  description = "Azure Bastion information"
  value = {
    name      = azurerm_bastion_host.main.name
    public_ip = azurerm_public_ip.bastion.ip_address
    fqdn      = azurerm_public_ip.bastion.fqdn
  }
}

# Monitoring Information
output "log_analytics_workspace" {
  description = "Log Analytics Workspace information"
  value = {
    name         = azurerm_log_analytics_workspace.main.name
    workspace_id = azurerm_log_analytics_workspace.main.workspace_id
    id           = azurerm_log_analytics_workspace.main.id
  }
  sensitive = true
}

output "application_insights" {
  description = "Application Insights information"
  value = {
    name               = azurerm_application_insights.main.name
    instrumentation_key = azurerm_application_insights.main.instrumentation_key
    connection_string  = azurerm_application_insights.main.connection_string
  }
  sensitive = true
}

# Private DNS Zones
output "private_dns_zones" {
  description = "Private DNS zones information"
  value = [
    {
      name = azurerm_private_dns_zone.key_vault.name
      id   = azurerm_private_dns_zone.key_vault.id
    }
  ]
}

# DDoS Protection
output "ddos_protection_plan" {
  description = "DDoS Protection Plan information"
  value = var.enable_ddos_protection ? {
    name = azurerm_network_ddos_protection_plan.main[0].name
    id   = azurerm_network_ddos_protection_plan.main[0].id
  } : null
}

# Connection Information
output "connection_information" {
  description = "Connection endpoints and important URLs"
  value = {
    application_url = "https://${azurerm_public_ip.app_gateway.ip_address}"
    bastion_url     = "https://${azurerm_public_ip.bastion.fqdn}"
    firewall_ip     = azurerm_firewall.main.ip_configuration[0].private_ip_address
  }
}

# Subnet Information
output "subnet_information" {
  description = "Subnet configuration details"
  value = {
    hub_subnets = {
      firewall = {
        name             = azurerm_subnet.hub_firewall.name
        address_prefixes = azurerm_subnet.hub_firewall.address_prefixes
        id               = azurerm_subnet.hub_firewall.id
      }
      bastion = {
        name             = azurerm_subnet.hub_bastion.name
        address_prefixes = azurerm_subnet.hub_bastion.address_prefixes
        id               = azurerm_subnet.hub_bastion.id
      }
      gateway = {
        name             = azurerm_subnet.hub_gateway.name
        address_prefixes = azurerm_subnet.hub_gateway.address_prefixes
        id               = azurerm_subnet.hub_gateway.id
      }
    }
    spoke_subnets = {
      app_gateway = {
        name             = azurerm_subnet.app_gateway.name
        address_prefixes = azurerm_subnet.app_gateway.address_prefixes
        id               = azurerm_subnet.app_gateway.id
      }
      frontend = {
        name             = azurerm_subnet.frontend.name
        address_prefixes = azurerm_subnet.frontend.address_prefixes
        id               = azurerm_subnet.frontend.id
      }
      backend = {
        name             = azurerm_subnet.backend.name
        address_prefixes = azurerm_subnet.backend.address_prefixes
        id               = azurerm_subnet.backend.id
      }
      private_endpoints = {
        name             = azurerm_subnet.private_endpoints.name
        address_prefixes = azurerm_subnet.private_endpoints.address_prefixes
        id               = azurerm_subnet.private_endpoints.id
      }
    }
  }
}

# VM Credentials (for initial access)
output "vm_credentials" {
  description = "VM administrator credentials"
  value = {
    username = var.vm_admin_username
    # Password is stored in Key Vault - retrieve with:
    # az keyvault secret show --vault-name <key_vault_name> --name vm-admin-password --query value -o tsv
    password_key_vault_secret = "vm-admin-password"
  }
  sensitive = true
}

# Well-Architected Framework Compliance
output "well_architected_compliance" {
  description = "Azure Well-Architected Framework compliance summary"
  value = {
    reliability = {
      multi_zone_deployment = true
      availability_zones    = data.azurerm_availability_zones.main.names
      redundancy_level     = "Zone-redundant"
      backup_strategy      = "Built-in platform backups"
    }
    security = {
      network_security    = "NSGs + Azure Firewall + WAF"
      identity_management = "Managed Identity"
      encryption_at_rest  = "Azure Disk Encryption"
      encryption_in_transit = "TLS/HTTPS"
      key_management      = "Azure Key Vault"
      private_endpoints   = true
    }
    cost_optimization = {
      autoscaling        = true
      vm_sizing_strategy = "Standard sizes with autoscaling"
      monitoring_costs   = "Log Analytics + Application Insights"
    }
    operational_excellence = {
      infrastructure_as_code = "Terraform"
      monitoring            = "Azure Monitor + Log Analytics"
      alerting              = "Azure Monitor Alerts"
      automation            = "VM Scale Set auto-healing"
    }
    performance_efficiency = {
      load_balancing     = "Application Gateway + Internal LB"
      caching_strategy   = "Application-level caching"
      scaling_strategy   = "Horizontal autoscaling"
      performance_monitoring = "Application Insights"
    }
  }
}