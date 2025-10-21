# Get current client configuration
data "azurerm_client_config" "current" {}

# Get available availability zones for the region
data "azurerm_availability_zones" "main" {
  location = var.location
}

# Random suffix for unique resource names
resource "random_id" "suffix" {
  byte_length = 4
}

# Generate secure passwords for VMs
resource "random_password" "vm_admin_password" {
  length  = 24
  special = true
  upper   = true
  lower   = true
  numeric = true
}

# CAF naming conventions
resource "azurecaf_name" "resource_group_hub" {
  name          = "${var.organization_name}-platform"
  resource_type = "azurerm_resource_group"
  suffixes      = [var.environment, var.location]
  clean_input   = true
}

resource "azurecaf_name" "resource_group_spoke" {
  name          = "${var.organization_name}-${var.project_name}"
  resource_type = "azurerm_resource_group"
  suffixes      = [var.environment, var.location]
  clean_input   = true
}