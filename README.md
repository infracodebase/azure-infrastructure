# Azure Landing Zone - Well-Architected Framework Implementation

This Terraform configuration implements a secure, scalable, and well-architected Azure Landing Zone following Microsoft's Azure Well-Architected Framework pillars and best practices.

## 🏗️ Architecture Overview

This implementation creates a comprehensive Azure Landing Zone with:

### **Platform Landing Zone (Hub)**
- **Hub Virtual Network** with centralized connectivity services
- **Azure Firewall** for network security and traffic filtering
- **Azure Bastion** for secure VM access
- **DDoS Protection Standard** for enhanced security
- **Private DNS Zones** for private endpoint resolution

### **Application Landing Zone (Spoke)**
- **Spoke Virtual Network** peered with hub
- **Application Gateway with WAF** for web application protection
- **Multi-zone Virtual Machine Scale Sets** for frontend and backend tiers
- **Internal Load Balancer** for backend traffic distribution
- **Azure Key Vault** for secure secrets management
- **Private Endpoints** for secure service communication

## 🏛️ Azure Well-Architected Framework Compliance

### 1. **Reliability** ✅
- **Multi-zone deployment** across 3 availability zones
- **Zone-redundant services** (Application Gateway, Load Balancer, Firewall)
- **Auto-healing** Virtual Machine Scale Sets
- **Health probes** and automatic failover
- **Backup and disaster recovery** built into platform services

### 2. **Security** 🔒
- **Zero-trust network architecture** with hub-spoke topology
- **Web Application Firewall (WAF)** with OWASP rules
- **Azure Firewall** with application and network rules
- **Network Security Groups** with least-privilege access
- **Private endpoints** for secure service communication
- **Azure Key Vault** for secrets and key management
- **Disk encryption** with customer-managed keys
- **Managed identities** for secure service authentication

### 3. **Cost Optimization** 💰
- **Auto-scaling** Virtual Machine Scale Sets
- **Right-sized** VM SKUs with scaling policies
- **Reserved capacity** planning through configuration
- **Resource tagging** for cost management and chargeback
- **Monitoring** for cost optimization insights

### 4. **Operational Excellence** 🚀
- **Infrastructure as Code** using Terraform
- **Consistent naming** with Azure CAF provider
- **Comprehensive monitoring** with Azure Monitor
- **Automated alerting** for critical metrics
- **Log aggregation** in Log Analytics workspace
- **Security hardening** scripts for VMs

### 5. **Performance Efficiency** ⚡
- **Load balancing** at multiple tiers
- **Horizontal scaling** with auto-scale rules
- **Performance monitoring** with Application Insights
- **Optimized VM sizes** and storage types
- **Network optimization** with proximity placement

## 📋 Prerequisites

1. **Azure CLI** installed and authenticated
2. **Terraform** >= 1.0 installed
3. **Azure subscription** with appropriate permissions
4. **Service Principal** or **User Account** with Contributor role

## 🚀 Quick Start

### 1. Clone and Configure

```bash
# Clone the repository
git clone <repository-url>
cd azure-landing-zone

# Copy and customize configuration
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your specific values
```

### 2. Initialize and Plan

```bash
# Initialize Terraform
terraform init

# Validate configuration
terraform validate

# Review the deployment plan
terraform plan
```

### 3. Deploy Infrastructure

```bash
# Apply the configuration
terraform apply

# Confirm by typing 'yes' when prompted
```

### 4. Access Your Infrastructure

After deployment, you'll receive outputs with connection information:

```bash
# View all outputs
terraform output

# Get Application Gateway public IP
terraform output -raw application_gateway
```

## 🔧 Configuration

### Core Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `environment` | Environment name (dev/test/prod) | `prod` | No |
| `location` | Primary Azure region | `East US 2` | No |
| `organization_name` | Organization name for naming | `contoso` | No |
| `vm_admin_username` | VM administrator username | `azureadmin` | No |
| `allowed_source_ip_ranges` | Allowed IP ranges for App Gateway | `["0.0.0.0/0"]` | No |

### Networking Configuration

```hcl
hub_vnet_address_space   = ["10.0.0.0/16"]
spoke_vnet_address_space = ["10.1.0.0/16"]
```

### Scaling Configuration

```hcl
frontend_vm_count = 2  # VMs per availability zone
backend_vm_count  = 2  # VMs per availability zone
frontend_vm_size  = "Standard_D2s_v3"
backend_vm_size   = "Standard_D2s_v3"
```

## 🔐 Security Features

### Network Security
- Hub-spoke network topology with controlled traffic flow
- Azure Firewall with application and network rules
- Network Security Groups with least-privilege rules
- DDoS Protection Standard
- Web Application Firewall with OWASP rule sets

### Identity and Access
- Managed identities for all services
- Azure Key Vault for secrets management
- Role-based access control (RBAC)
- Private endpoints for secure communication

### Data Protection
- Encryption at rest with customer-managed keys
- Encryption in transit with TLS/HTTPS
- Key Vault integration for certificate management
- Secure VM credential management

## 📊 Monitoring and Observability

### Comprehensive Monitoring Stack
- **Azure Monitor** for metrics and alerts
- **Log Analytics** for centralized logging
- **Application Insights** for application performance
- **Azure Workbooks** for custom dashboards

### Pre-configured Alerts
- High CPU usage on VM Scale Sets
- Application Gateway response time issues
- Load Balancer health probe failures
- Security-related network events

### Logging Strategy
- All Azure resources configured with diagnostic settings
- Centralized log collection in Log Analytics
- Security logs for audit and compliance
- Performance metrics for optimization

## 🎛️ Management Operations

### VM Management

```bash
# Connect via Bastion (Azure Portal)
# Use Azure Bastion to securely connect to VMs

# Retrieve VM password from Key Vault
az keyvault secret show --vault-name <key-vault-name> --name vm-admin-password --query value -o tsv

# Scale VM Scale Sets
az vmss scale --resource-group <rg-name> --name <vmss-name> --new-capacity 5
```

### Monitoring Operations

```bash
# View Application Insights metrics
az monitor app-insights query --app <app-name> --analytics-query "requests | summarize count() by bin(timestamp, 1h)"

# Check firewall logs
az monitor log-analytics query --workspace <workspace-id> --analytics-query "AzureDiagnostics | where Category == 'AzureFirewallApplicationRule'"
```

## 🔄 Scaling and Updates

### Horizontal Scaling
- VM Scale Sets automatically scale based on CPU/memory metrics
- Application Gateway auto-scales based on traffic
- Configure custom scaling rules in the autoscale settings

### Vertical Scaling
- Update VM SKU sizes in variables
- Apply changes with `terraform plan` and `terraform apply`

### Updates and Patching
- VM Scale Sets configured with automatic OS updates
- Application updates through custom script extensions
- Database updates through maintenance windows

## 🛡️ Security Best Practices

### Network Security
1. **Restrict source IP ranges** in `allowed_source_ip_ranges`
2. **Review firewall rules** regularly for least privilege
3. **Monitor NSG flow logs** for unusual traffic patterns
4. **Enable Just-In-Time (JIT)** access for VMs

### Identity Management
1. **Use managed identities** wherever possible
2. **Rotate secrets** in Key Vault regularly
3. **Review access permissions** quarterly
4. **Enable conditional access** policies

### Data Protection
1. **Enable backup** for critical data
2. **Test restore procedures** regularly
3. **Implement data classification** tagging
4. **Monitor data access** patterns

## 🧪 Testing and Validation

### Infrastructure Tests

```bash
# Test network connectivity
az network watcher test-connectivity --source-resource <vm-resource-id> --dest-address <destination-ip> --dest-port 80

# Test Application Gateway health
curl -I http://<app-gateway-public-ip>/health

# Validate firewall rules
az network firewall show --resource-group <rg-name> --name <firewall-name>
```

### Security Tests
- Vulnerability scanning with Microsoft Defender for Cloud
- Network penetration testing (coordinate with Azure support)
- Web application security testing through Application Gateway

## 🚨 Troubleshooting

### Common Issues

1. **VM Scale Set deployment failures**
   ```bash
   # Check activity logs
   az monitor activity-log list --resource-group <rg-name> --max-events 50
   ```

2. **Application Gateway backend health issues**
   ```bash
   # Check backend health
   az network application-gateway show-backend-health --resource-group <rg-name> --name <app-gateway-name>
   ```

3. **Key Vault access issues**
   ```bash
   # Verify access policies
   az keyvault show --name <key-vault-name> --query properties.accessPolicies
   ```

### Logs and Diagnostics
- All services configured with diagnostic settings
- Check Azure Monitor logs for detailed error information
- Use Log Analytics queries for troubleshooting

## 📚 Additional Resources

- [Azure Well-Architected Framework](https://docs.microsoft.com/en-us/azure/architecture/framework/)
- [Azure Landing Zones](https://docs.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/)
- [Azure Security Baseline](https://docs.microsoft.com/en-us/security/benchmark/azure/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For issues and questions:
1. Check the troubleshooting section
2. Review Azure documentation
3. Open an issue in the repository
4. Contact the platform team

---

**Built with ❤️ following Azure Well-Architected Framework principles**