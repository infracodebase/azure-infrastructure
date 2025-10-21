# Configure the Azure Provider
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }

    key_vault {
      purge_soft_delete_on_destroy          = true
      recover_soft_deleted_key_vaults       = true
      purge_soft_deleted_keys_on_destroy    = true
      purge_soft_deleted_secrets_on_destroy = true
    }

    application_insights {
      disable_generated_rule = true
    }
  }

  # Enable these for production
  # subscription_id = var.subscription_id
  # tenant_id       = var.tenant_id
}

# Azure CAF naming provider for consistent resource naming
provider "azurecaf" {}

provider "random" {}