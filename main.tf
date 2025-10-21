#####################################
# Azure Landing Zone Architecture
# Following Azure Well-Architected Framework
#####################################

# Platform Landing Zone Resource Group
resource "azurerm_resource_group" "hub" {
  name     = azurecaf_name.resource_group_hub.result
  location = var.location
  tags     = var.tags
}

# Application Landing Zone Resource Group
resource "azurerm_resource_group" "spoke" {
  name     = azurecaf_name.resource_group_spoke.result
  location = var.location
  tags     = var.tags
}

# Log Analytics Workspace for centralized monitoring
resource "azurerm_log_analytics_workspace" "main" {
  name                = "${var.organization_name}-law-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  sku                = "PerGB2018"
  retention_in_days  = var.log_retention_days

  tags = var.tags
}

# Application Insights for application monitoring
resource "azurerm_application_insights" "main" {
  name                = "${var.organization_name}-ai-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  application_type   = "web"
  workspace_id       = azurerm_log_analytics_workspace.main.id

  tags = var.tags
}

#####################################
# HUB VIRTUAL NETWORK (Platform LZ)
#####################################

# DDoS Protection Plan
resource "azurerm_network_ddos_protection_plan" "main" {
  count               = var.enable_ddos_protection ? 1 : 0
  name                = "${var.organization_name}-ddos-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location

  tags = var.tags
}

# Hub Virtual Network
resource "azurerm_virtual_network" "hub" {
  name                = "${var.organization_name}-hub-vnet-${var.environment}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  address_space      = var.hub_vnet_address_space

  # Enable DDoS protection
  dynamic "ddos_protection_plan" {
    for_each = var.enable_ddos_protection ? [1] : []
    content {
      id     = azurerm_network_ddos_protection_plan.main[0].id
      enable = true
    }
  }

  tags = var.tags
}

# Hub Subnets
resource "azurerm_subnet" "hub_firewall" {
  name                 = "AzureFirewallSubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_subnet" "hub_bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.2.0/24"]
}

resource "azurerm_subnet" "hub_gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.3.0/24"]
}

# Azure Firewall Public IP
resource "azurerm_public_ip" "firewall" {
  name                = "${var.organization_name}-fw-pip-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  allocation_method   = "Static"
  sku                = "Standard"
  zones              = ["1", "2", "3"]

  tags = var.tags
}

# Azure Firewall
resource "azurerm_firewall" "main" {
  name                = "${var.organization_name}-fw-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  sku_name           = "AZFW_VNet"
  sku_tier           = "Standard"
  zones              = ["1", "2", "3"]

  ip_configuration {
    name                 = "configuration"
    subnet_id           = azurerm_subnet.hub_firewall.id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }

  tags = var.tags
}

# Azure Bastion Public IP
resource "azurerm_public_ip" "bastion" {
  name                = "${var.organization_name}-bastion-pip-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  allocation_method   = "Static"
  sku                = "Standard"

  tags = var.tags
}

# Azure Bastion Host
resource "azurerm_bastion_host" "main" {
  name                = "${var.organization_name}-bastion-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  sku                = "Standard"

  copy_paste_enabled     = true
  file_copy_enabled     = true
  ip_connect_enabled    = true
  shareable_link_enabled = false
  tunneling_enabled     = true

  ip_configuration {
    name                 = "configuration"
    subnet_id           = azurerm_subnet.hub_bastion.id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }

  tags = var.tags
}