#!/bin/bash

# Azure Landing Zone Validation Script
# This script validates the Terraform configuration and performs security checks

set -e

echo "🚀 Azure Landing Zone Validation Script"
echo "======================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    local status=$1
    local message=$2
    case $status in
        "SUCCESS")
            echo -e "${GREEN}✅ $message${NC}"
            ;;
        "WARNING")
            echo -e "${YELLOW}⚠️  $message${NC}"
            ;;
        "ERROR")
            echo -e "${RED}❌ $message${NC}"
            ;;
        "INFO")
            echo -e "${BLUE}ℹ️  $message${NC}"
            ;;
    esac
}

# Check prerequisites
echo -e "\n${BLUE}📋 Checking Prerequisites${NC}"
echo "------------------------"

# Check if Terraform is installed
if command -v terraform &> /dev/null; then
    TERRAFORM_VERSION=$(terraform version -json | jq -r '.terraform_version')
    print_status "SUCCESS" "Terraform $TERRAFORM_VERSION is installed"
else
    print_status "ERROR" "Terraform is not installed. Please install Terraform >= 1.0"
    exit 1
fi

# Check if Azure CLI is installed
if command -v az &> /dev/null; then
    AZ_VERSION=$(az version --query '"azure-cli"' -o tsv)
    print_status "SUCCESS" "Azure CLI $AZ_VERSION is installed"
else
    print_status "ERROR" "Azure CLI is not installed. Please install Azure CLI"
    exit 1
fi

# Check if jq is installed
if command -v jq &> /dev/null; then
    print_status "SUCCESS" "jq is installed"
else
    print_status "WARNING" "jq is not installed. Some validations may be limited"
fi

# Check Azure CLI authentication
echo -e "\n${BLUE}🔐 Checking Azure Authentication${NC}"
echo "-------------------------------"

if az account show &> /dev/null; then
    SUBSCRIPTION_NAME=$(az account show --query 'name' -o tsv)
    SUBSCRIPTION_ID=$(az account show --query 'id' -o tsv)
    print_status "SUCCESS" "Authenticated to Azure subscription: $SUBSCRIPTION_NAME ($SUBSCRIPTION_ID)"
else
    print_status "ERROR" "Not authenticated to Azure. Run 'az login' first"
    exit 1
fi

# Validate Terraform configuration
echo -e "\n${BLUE}🔧 Validating Terraform Configuration${NC}"
echo "-----------------------------------"

# Initialize Terraform
if terraform init -backend=false &> /dev/null; then
    print_status "SUCCESS" "Terraform initialization completed"
else
    print_status "ERROR" "Terraform initialization failed"
    exit 1
fi

# Validate Terraform syntax
if terraform validate &> /dev/null; then
    print_status "SUCCESS" "Terraform configuration is valid"
else
    print_status "ERROR" "Terraform validation failed"
    terraform validate
    exit 1
fi

# Check for required files
echo -e "\n${BLUE}📁 Checking Required Files${NC}"
echo "-------------------------"

REQUIRED_FILES=(
    "main.tf"
    "variables.tf"
    "outputs.tf"
    "providers.tf"
    "versions.tf"
    "spoke.tf"
    "security.tf"
    "app-gateway.tf"
    "compute.tf"
    "monitoring.tf"
    "scripts/frontend-setup.sh"
    "scripts/backend-setup.sh"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [[ -f "$file" ]]; then
        print_status "SUCCESS" "Found $file"
    else
        print_status "ERROR" "Missing required file: $file"
        exit 1
    fi
done

# Check terraform.tfvars
if [[ -f "terraform.tfvars" ]]; then
    print_status "SUCCESS" "Found terraform.tfvars"
else
    print_status "WARNING" "terraform.tfvars not found. Using default values."
    print_status "INFO" "Copy terraform.tfvars.example to terraform.tfvars and customize"
fi

# Security validation
echo -e "\n${BLUE}🛡️  Security Configuration Validation${NC}"
echo "------------------------------------"

# Check for security best practices in configuration
print_status "INFO" "Validating security configurations..."

# Check if DDoS protection is enabled (grep for enable_ddos_protection)
if grep -q "enable_ddos_protection.*=.*true" terraform.tfvars 2>/dev/null || grep -q "enable_ddos_protection.*=.*true" variables.tf; then
    print_status "SUCCESS" "DDoS protection is enabled"
else
    print_status "WARNING" "Consider enabling DDoS protection for production environments"
fi

# Check for WAF configuration
if grep -q "azurerm_web_application_firewall_policy" *.tf; then
    print_status "SUCCESS" "Web Application Firewall policy is configured"
else
    print_status "ERROR" "Web Application Firewall policy not found"
fi

# Check for Key Vault configuration
if grep -q "azurerm_key_vault" *.tf; then
    print_status "SUCCESS" "Azure Key Vault is configured"
else
    print_status "ERROR" "Azure Key Vault configuration not found"
fi

# Check for private endpoints
if grep -q "azurerm_private_endpoint" *.tf; then
    print_status "SUCCESS" "Private endpoints are configured"
else
    print_status "WARNING" "Consider using private endpoints for enhanced security"
fi

# Well-Architected Framework validation
echo -e "\n${BLUE}🏗️  Well-Architected Framework Validation${NC}"
echo "----------------------------------------"

print_status "INFO" "Checking Well-Architected Framework compliance..."

# Reliability
if grep -q "zones.*=.*\[" *.tf; then
    print_status "SUCCESS" "Multi-zone deployment configured (Reliability)"
else
    print_status "WARNING" "Consider multi-zone deployment for better reliability"
fi

# Security
SECURITY_FEATURES=("azurerm_network_security_group" "azurerm_firewall" "azurerm_key_vault" "azurerm_web_application_firewall_policy")
for feature in "${SECURITY_FEATURES[@]}"; do
    if grep -q "$feature" *.tf; then
        print_status "SUCCESS" "$feature configured (Security)"
    else
        print_status "WARNING" "$feature not found"
    fi
done

# Cost Optimization
if grep -q "azurerm_monitor_autoscale_setting" *.tf; then
    print_status "SUCCESS" "Auto-scaling configured (Cost Optimization)"
else
    print_status "WARNING" "Consider implementing auto-scaling for cost optimization"
fi

# Operational Excellence
if grep -q "azurerm_log_analytics_workspace" *.tf; then
    print_status "SUCCESS" "Monitoring and logging configured (Operational Excellence)"
else
    print_status "ERROR" "Log Analytics workspace not found"
fi

# Performance Efficiency
if grep -q "azurerm_application_gateway" *.tf && grep -q "azurerm_lb" *.tf; then
    print_status "SUCCESS" "Load balancing configured (Performance Efficiency)"
else
    print_status "WARNING" "Load balancing configuration incomplete"
fi

# Resource naming validation
echo -e "\n${BLUE}📝 Resource Naming Validation${NC}"
echo "-----------------------------"

if grep -q "azurecaf_name" *.tf; then
    print_status "SUCCESS" "Azure CAF naming conventions are used"
else
    print_status "WARNING" "Consider using Azure CAF naming conventions"
fi

# Terraform plan validation (if tfvars exists)
if [[ -f "terraform.tfvars" ]]; then
    echo -e "\n${BLUE}📊 Terraform Plan Validation${NC}"
    echo "---------------------------"

    print_status "INFO" "Running terraform plan..."
    if terraform plan -out=tfplan &> /dev/null; then
        RESOURCE_COUNT=$(terraform show -json tfplan 2>/dev/null | jq '.planned_values.root_module.resources | length' 2>/dev/null || echo "Unknown")
        print_status "SUCCESS" "Terraform plan succeeded. Resources to create: $RESOURCE_COUNT"
        rm -f tfplan
    else
        print_status "ERROR" "Terraform plan failed. Please check your configuration."
        terraform plan
        exit 1
    fi
fi

# Final summary
echo -e "\n${BLUE}📋 Validation Summary${NC}"
echo "===================="

print_status "SUCCESS" "Azure Landing Zone configuration validation completed!"

echo -e "\n${GREEN}✨ Next Steps:${NC}"
echo "1. Review and customize terraform.tfvars (if not done already)"
echo "2. Run 'terraform plan' to review the deployment plan"
echo "3. Run 'terraform apply' to deploy the infrastructure"
echo "4. Monitor the deployment through Azure Portal"
echo "5. Test the deployed services using the output URLs"

echo -e "\n${YELLOW}⚠️  Important Notes:${NC}"
echo "• Ensure you have appropriate Azure permissions (Contributor role minimum)"
echo "• Review the estimated costs before deployment"
echo "• Update allowed_source_ip_ranges with your actual IP ranges"
echo "• Configure email addresses in the monitoring action group"
echo "• Test the disaster recovery procedures after deployment"

echo -e "\n${BLUE}📚 Documentation:${NC}"
echo "• README.md - Complete setup and usage guide"
echo "• terraform.tfvars.example - Configuration examples"
echo "• outputs.tf - Deployment outputs and connection info"

echo -e "\n🎉 Ready to deploy your secure, well-architected Azure Landing Zone!"