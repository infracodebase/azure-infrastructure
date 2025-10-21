#####################################
# SECURITY SERVICES
#####################################

# Key Vault for secure secret storage
resource "azurerm_key_vault" "main" {
  name                        = "${var.organization_name}-kv-${var.environment}-${random_id.suffix.hex}"
  resource_group_name         = azurerm_resource_group.spoke.name
  location                   = azurerm_resource_group.spoke.location
  enabled_for_disk_encryption = true
  enabled_for_deployment      = true
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  soft_delete_retention_days  = 7
  purge_protection_enabled   = true
  sku_name                   = "standard"

  # Enable network access restrictions
  network_acls {
    default_action             = "Deny"
    bypass                     = "AzureServices"
    virtual_network_subnet_ids = [
      azurerm_subnet.frontend.id,
      azurerm_subnet.backend.id,
      azurerm_subnet.private_endpoints.id
    ]
  }

  tags = var.tags
}

# Key Vault Access Policy for current user/service principal
resource "azurerm_key_vault_access_policy" "current" {
  key_vault_id = azurerm_key_vault.main.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = data.azurerm_client_config.current.object_id

  key_permissions = [
    "Get", "List", "Update", "Create", "Import", "Delete", "Recover", "Backup", "Restore",
    "Decrypt", "Encrypt", "Sign", "Verify", "WrapKey", "UnwrapKey"
  ]

  secret_permissions = [
    "Get", "List", "Set", "Delete", "Recover", "Backup", "Restore", "Purge"
  ]

  certificate_permissions = [
    "Get", "List", "Update", "Create", "Import", "Delete", "Recover", "Backup", "Restore",
    "ManageContacts", "ManageIssuers", "GetIssuers", "ListIssuers", "SetIssuers", "DeleteIssuers"
  ]
}

# Store VM admin password in Key Vault
resource "azurerm_key_vault_secret" "vm_admin_password" {
  name         = "vm-admin-password"
  value        = random_password.vm_admin_password.result
  key_vault_id = azurerm_key_vault.main.id

  depends_on = [azurerm_key_vault_access_policy.current]

  tags = var.tags
}

# Private DNS Zone for Key Vault
resource "azurerm_private_dns_zone" "key_vault" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.hub.name

  tags = var.tags
}

# Link private DNS zone to Hub VNet
resource "azurerm_private_dns_zone_virtual_network_link" "key_vault_hub" {
  name                  = "key-vault-hub-link"
  resource_group_name   = azurerm_resource_group.hub.name
  private_dns_zone_name = azurerm_private_dns_zone.key_vault.name
  virtual_network_id    = azurerm_virtual_network.hub.id
  registration_enabled  = false

  tags = var.tags
}

# Link private DNS zone to Spoke VNet
resource "azurerm_private_dns_zone_virtual_network_link" "key_vault_spoke" {
  name                  = "key-vault-spoke-link"
  resource_group_name   = azurerm_resource_group.hub.name
  private_dns_zone_name = azurerm_private_dns_zone.key_vault.name
  virtual_network_id    = azurerm_virtual_network.spoke.id
  registration_enabled  = false

  tags = var.tags
}

# Private Endpoint for Key Vault
resource "azurerm_private_endpoint" "key_vault" {
  name                = "${var.organization_name}-kv-pe-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  subnet_id          = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "key-vault-connection"
    private_connection_resource_id = azurerm_key_vault.main.id
    subresource_names             = ["vault"]
    is_manual_connection          = false
  }

  private_dns_zone_group {
    name                 = "key-vault-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.key_vault.id]
  }

  tags = var.tags
}

#####################################
# AZURE FIREWALL RULES
#####################################

# Firewall Network Rules
resource "azurerm_firewall_network_rule_collection" "main" {
  name                = "NetworkRules"
  azure_firewall_name = azurerm_firewall.main.name
  resource_group_name = azurerm_resource_group.hub.name
  priority            = 200
  action              = "Allow"

  rule {
    name                  = "AllowAzureServices"
    source_addresses      = ["10.1.0.0/16"]
    destination_ports     = ["443", "80"]
    destination_addresses = ["AzureCloud"]
    protocols             = ["TCP"]
  }

  rule {
    name                  = "AllowDNS"
    source_addresses      = ["10.1.0.0/16"]
    destination_ports     = ["53"]
    destination_addresses = ["8.8.8.8", "8.8.4.4"]
    protocols             = ["TCP", "UDP"]
  }

  rule {
    name                  = "AllowNTP"
    source_addresses      = ["10.1.0.0/16"]
    destination_ports     = ["123"]
    destination_addresses = ["*"]
    protocols             = ["UDP"]
  }
}

# Firewall Application Rules
resource "azurerm_firewall_application_rule_collection" "main" {
  name                = "ApplicationRules"
  azure_firewall_name = azurerm_firewall.main.name
  resource_group_name = azurerm_resource_group.hub.name
  priority            = 200
  action              = "Allow"

  rule {
    name             = "AllowAzureServices"
    source_addresses = ["10.1.0.0/16"]

    target_fqdns = [
      "*.azure.com",
      "*.microsoftonline.com",
      "*.windows.net",
      "*.azurecr.io",
      "*.blob.core.windows.net"
    ]

    protocol {
      port = "443"
      type = "Https"
    }

    protocol {
      port = "80"
      type = "Http"
    }
  }

  rule {
    name             = "AllowUpdates"
    source_addresses = ["10.1.0.0/16"]

    target_fqdns = [
      "*.ubuntu.com",
      "*.microsoft.com",
      "download.docker.com",
      "registry-1.docker.io"
    ]

    protocol {
      port = "443"
      type = "Https"
    }

    protocol {
      port = "80"
      type = "Http"
    }
  }
}