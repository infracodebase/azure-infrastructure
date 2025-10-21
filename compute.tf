#####################################
# VIRTUAL MACHINE SCALE SETS
#####################################

# Managed Identity for VM Scale Sets
resource "azurerm_user_assigned_identity" "vmss" {
  name                = "${var.organization_name}-vmss-identity-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location

  tags = var.tags
}

# Key Vault Access Policy for VMSS Managed Identity
resource "azurerm_key_vault_access_policy" "vmss" {
  key_vault_id = azurerm_key_vault.main.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = azurerm_user_assigned_identity.vmss.principal_id

  secret_permissions = [
    "Get", "List"
  ]
}

# Custom Script Extension to configure VMs
locals {
  frontend_script = base64encode(templatefile("${path.module}/scripts/frontend-setup.sh", {
    environment = var.environment
  }))

  backend_script = base64encode(templatefile("${path.module}/scripts/backend-setup.sh", {
    environment = var.environment
  }))
}

#####################################
# FRONTEND VIRTUAL MACHINE SCALE SET
#####################################

resource "azurerm_linux_virtual_machine_scale_set" "frontend" {
  name                = "${var.organization_name}-frontend-vmss-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  sku                = var.frontend_vm_size
  instances          = var.frontend_vm_count * length(data.azurerm_availability_zones.main.names)

  # Zone distribution
  zones = data.azurerm_availability_zones.main.names

  # Upgrade settings
  upgrade_mode = "Automatic"

  # Health settings
  health_probe_id = azurerm_lb_probe.backend.id

  # Disable password authentication
  disable_password_authentication = false
  admin_username                 = var.vm_admin_username
  admin_password                 = random_password.vm_admin_password.result

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-focal"
    sku       = "20_04-lts-gen2"
    version   = "latest"
  }

  os_disk {
    storage_account_type = "Premium_LRS"
    caching             = "ReadWrite"
    disk_size_gb        = 30

    # Enable encryption at rest
    disk_encryption_set_id = azurerm_disk_encryption_set.main.id
  }

  network_interface {
    name    = "frontend-nic"
    primary = true

    ip_configuration {
      name                                         = "internal"
      primary                                      = true
      subnet_id                                   = azurerm_subnet.frontend.id
      application_gateway_backend_address_pool_ids = [azurerm_application_gateway.main.backend_address_pool[0].id]
    }
  }

  # Managed Identity
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.vmss.id]
  }

  # Custom Script Extension
  extension {
    name                       = "CustomScript"
    publisher                  = "Microsoft.Azure.Extensions"
    type                      = "CustomScript"
    type_handler_version      = "2.1"
    auto_upgrade_minor_version = true

    settings = jsonencode({
      script = local.frontend_script
    })
  }

  # Automatic OS upgrades
  automatic_os_upgrade_policy {
    disable_automatic_rollback  = false
    enable_automatic_os_upgrade = true
  }

  # Rolling upgrade policy
  rolling_upgrade_policy {
    max_batch_instance_percent              = 20
    max_unhealthy_instance_percent         = 20
    max_unhealthy_upgraded_instance_percent = 5
    pause_time_between_batches            = "PT0S"
  }

  tags = var.tags

  depends_on = [azurerm_key_vault_access_policy.vmss]
}

#####################################
# BACKEND VIRTUAL MACHINE SCALE SET
#####################################

resource "azurerm_linux_virtual_machine_scale_set" "backend" {
  name                = "${var.organization_name}-backend-vmss-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  sku                = var.backend_vm_size
  instances          = var.backend_vm_count * length(data.azurerm_availability_zones.main.names)

  # Zone distribution
  zones = data.azurerm_availability_zones.main.names

  # Upgrade settings
  upgrade_mode = "Automatic"

  # Health settings
  health_probe_id = azurerm_lb_probe.backend.id

  # Disable password authentication
  disable_password_authentication = false
  admin_username                 = var.vm_admin_username
  admin_password                 = random_password.vm_admin_password.result

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-focal"
    sku       = "20_04-lts-gen2"
    version   = "latest"
  }

  os_disk {
    storage_account_type = "Premium_LRS"
    caching             = "ReadWrite"
    disk_size_gb        = 30

    # Enable encryption at rest
    disk_encryption_set_id = azurerm_disk_encryption_set.main.id
  }

  network_interface {
    name    = "backend-nic"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = azurerm_subnet.backend.id
      load_balancer_backend_address_pool_ids = [azurerm_lb_backend_address_pool.backend.id]
    }
  }

  # Managed Identity
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.vmss.id]
  }

  # Custom Script Extension
  extension {
    name                       = "CustomScript"
    publisher                  = "Microsoft.Azure.Extensions"
    type                      = "CustomScript"
    type_handler_version      = "2.1"
    auto_upgrade_minor_version = true

    settings = jsonencode({
      script = local.backend_script
    })
  }

  # Automatic OS upgrades
  automatic_os_upgrade_policy {
    disable_automatic_rollback  = false
    enable_automatic_os_upgrade = true
  }

  # Rolling upgrade policy
  rolling_upgrade_policy {
    max_batch_instance_percent              = 20
    max_unhealthy_instance_percent         = 20
    max_unhealthy_upgraded_instance_percent = 5
    pause_time_between_batches            = "PT0S"
  }

  tags = var.tags

  depends_on = [azurerm_key_vault_access_policy.vmss]
}

#####################################
# DISK ENCRYPTION SET
#####################################

# Key for disk encryption
resource "azurerm_key_vault_key" "disk_encryption" {
  name         = "disk-encryption-key"
  key_vault_id = azurerm_key_vault.main.id
  key_type     = "RSA"
  key_size     = 2048

  key_opts = [
    "decrypt",
    "encrypt",
    "sign",
    "unwrapKey",
    "verify",
    "wrapKey",
  ]

  depends_on = [azurerm_key_vault_access_policy.current]

  tags = var.tags
}

# Disk Encryption Set
resource "azurerm_disk_encryption_set" "main" {
  name                = "${var.organization_name}-des-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  key_vault_key_id    = azurerm_key_vault_key.disk_encryption.id

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# Grant the DiskEncryptionSet access to KeyVault
resource "azurerm_key_vault_access_policy" "disk_encryption_set" {
  key_vault_id = azurerm_key_vault.main.id
  tenant_id    = azurerm_disk_encryption_set.main.identity[0].tenant_id
  object_id    = azurerm_disk_encryption_set.main.identity[0].principal_id

  key_permissions = [
    "Get",
    "UnwrapKey",
    "WrapKey",
  ]
}

#####################################
# AUTOSCALING SETTINGS
#####################################

# Monitor Autoscale Setting for Frontend
resource "azurerm_monitor_autoscale_setting" "frontend" {
  name                = "${var.organization_name}-frontend-autoscale-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  target_resource_id = azurerm_linux_virtual_machine_scale_set.frontend.id

  profile {
    name = "defaultProfile"

    capacity {
      default = var.frontend_vm_count * length(data.azurerm_availability_zones.main.names)
      minimum = var.frontend_vm_count * length(data.azurerm_availability_zones.main.names)
      maximum = 20
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.frontend.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = 75
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "2"
        cooldown  = "PT5M"
      }
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.frontend.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = 25
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT10M"
      }
    }
  }

  notification {
    email {
      send_to_subscription_administrator    = true
      send_to_subscription_co_administrator = true
      custom_emails                        = []
    }
  }

  tags = var.tags
}

# Monitor Autoscale Setting for Backend
resource "azurerm_monitor_autoscale_setting" "backend" {
  name                = "${var.organization_name}-backend-autoscale-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  target_resource_id = azurerm_linux_virtual_machine_scale_set.backend.id

  profile {
    name = "defaultProfile"

    capacity {
      default = var.backend_vm_count * length(data.azurerm_availability_zones.main.names)
      minimum = var.backend_vm_count * length(data.azurerm_availability_zones.main.names)
      maximum = 20
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.backend.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = 75
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "2"
        cooldown  = "PT5M"
      }
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.backend.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = 25
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT10M"
      }
    }
  }

  notification {
    email {
      send_to_subscription_administrator    = true
      send_to_subscription_co_administrator = true
      custom_emails                        = []
    }
  }

  tags = var.tags
}