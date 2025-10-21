# Environment Configuration
variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "Environment must be dev, test, or prod."
  }
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US 2"
}

variable "secondary_location" {
  description = "Secondary Azure region for DR"
  type        = string
  default     = "West US 2"
}

# Organization Configuration
variable "organization_name" {
  description = "Organization name for resource naming"
  type        = string
  default     = "contoso"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "webapp"
}

# Networking Configuration
variable "hub_vnet_address_space" {
  description = "Address space for hub virtual network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "spoke_vnet_address_space" {
  description = "Address space for spoke virtual network"
  type        = list(string)
  default     = ["10.1.0.0/16"]
}

# Application Configuration
variable "vm_admin_username" {
  description = "Admin username for virtual machines"
  type        = string
  default     = "azureadmin"
}

variable "frontend_vm_count" {
  description = "Number of frontend VMs per zone"
  type        = number
  default     = 2
}

variable "backend_vm_count" {
  description = "Number of backend VMs per zone"
  type        = number
  default     = 2
}

variable "frontend_vm_size" {
  description = "Size of frontend VMs"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "backend_vm_size" {
  description = "Size of backend VMs"
  type        = string
  default     = "Standard_D2s_v3"
}

# Security Configuration
variable "allowed_source_ip_ranges" {
  description = "List of allowed source IP ranges for Application Gateway"
  type        = list(string)
  default     = ["0.0.0.0/0"] # Restrict this in production
}

variable "enable_ddos_protection" {
  description = "Enable DDoS protection standard"
  type        = bool
  default     = true
}

# Tags
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    Environment   = "prod"
    Project       = "Azure-Landing-Zone"
    Owner         = "Platform-Team"
    CostCenter    = "IT"
    Criticality   = "High"
    DataClass     = "Internal"
    Architecture  = "Well-Architected"
  }
}

# Monitoring Configuration
variable "log_retention_days" {
  description = "Log Analytics workspace retention period in days"
  type        = number
  default     = 90
}

variable "enable_monitoring" {
  description = "Enable comprehensive monitoring and diagnostics"
  type        = bool
  default     = true
}