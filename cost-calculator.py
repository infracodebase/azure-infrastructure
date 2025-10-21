#!/usr/bin/env python3
"""
Azure Landing Zone Cost Calculator
Interactive tool to estimate monthly costs based on configuration
"""

import sys

class AzureLandingZoneCostCalculator:
    def __init__(self):
        # Base pricing (USD/month) - East US 2, Pay-as-you-go
        self.prices = {
            'firewall': {
                'fixed': 912.50,
                'data_processing_per_gb': 0.016
            },
            'bastion_standard': 131.40,
            'ddos_protection': 2944.00,
            'public_ip_standard': 3.65,
            'app_gateway_v2': {
                'fixed': 246.00,
                'compute_unit_hour': 0.0144
            },
            'internal_lb': 21.90,
            'vm_d2s_v3': 70.08,
            'premium_ssd_p10': 19.71,
            'key_vault_operations_per_10k': 0.03,
            'private_endpoint': 7.30,
            'private_dns_zone': 0.50,
            'log_analytics_per_gb': 2.30,
            'app_insights_per_gb': 2.30,
            'vnet_peering_per_gb': 0.01
        }

    def get_user_input(self, prompt, default=None, input_type=int):
        """Get user input with validation"""
        while True:
            try:
                if default is not None:
                    user_input = input(f"{prompt} [default: {default}]: ").strip()
                    if not user_input:
                        return default
                else:
                    user_input = input(f"{prompt}: ").strip()

                if input_type == int:
                    return int(user_input)
                elif input_type == float:
                    return float(user_input)
                elif input_type == bool:
                    return user_input.lower() in ['y', 'yes', 'true', '1']
                else:
                    return user_input
            except ValueError:
                print(f"Please enter a valid {input_type.__name__}")

    def calculate_costs(self):
        """Main cost calculation function"""
        print("🧮 Azure Landing Zone Cost Calculator")
        print("=" * 50)

        # Get configuration inputs
        print("\n📋 Configuration Parameters:")
        print("-" * 30)

        # Environment type
        print("\nEnvironment Types:")
        print("1. Development (reduced configuration)")
        print("2. Production (full configuration)")
        print("3. Enterprise (enhanced configuration)")
        print("4. Custom")

        env_type = self.get_user_input("Select environment type (1-4)", 2)

        if env_type == 1:  # Development
            config = self.get_dev_config()
        elif env_type == 2:  # Production
            config = self.get_prod_config()
        elif env_type == 3:  # Enterprise
            config = self.get_enterprise_config()
        else:  # Custom
            config = self.get_custom_config()

        # Calculate costs
        costs = self.calculate_all_costs(config)

        # Display results
        self.display_results(costs, config)

        # Cost optimization suggestions
        self.show_optimization_suggestions(costs, config)

        return costs

    def get_dev_config(self):
        """Development environment configuration"""
        return {
            'zones': 1,
            'frontend_vms_per_zone': 1,
            'backend_vms_per_zone': 1,
            'vm_size_multiplier': 0.6,  # Smaller VMs
            'enable_ddos': False,
            'enable_bastion': True,
            'data_transfer_gb': 100,
            'log_analytics_gb': 10,
            'app_insights_gb': 5,
            'environment': 'Development'
        }

    def get_prod_config(self):
        """Production environment configuration"""
        return {
            'zones': 3,
            'frontend_vms_per_zone': 2,
            'backend_vms_per_zone': 2,
            'vm_size_multiplier': 1.0,
            'enable_ddos': True,
            'enable_bastion': True,
            'data_transfer_gb': 500,
            'log_analytics_gb': 100,
            'app_insights_gb': 50,
            'environment': 'Production'
        }

    def get_enterprise_config(self):
        """Enterprise environment configuration"""
        return {
            'zones': 3,
            'frontend_vms_per_zone': 3,
            'backend_vms_per_zone': 3,
            'vm_size_multiplier': 1.5,  # Larger VMs
            'enable_ddos': True,
            'enable_bastion': True,
            'data_transfer_gb': 1000,
            'log_analytics_gb': 500,
            'app_insights_gb': 200,
            'environment': 'Enterprise'
        }

    def get_custom_config(self):
        """Custom configuration from user input"""
        print("\n🔧 Custom Configuration:")

        config = {
            'zones': self.get_user_input("Number of availability zones", 3),
            'frontend_vms_per_zone': self.get_user_input("Frontend VMs per zone", 2),
            'backend_vms_per_zone': self.get_user_input("Backend VMs per zone", 2),
            'vm_size_multiplier': self.get_user_input("VM size multiplier (0.5=small, 1.0=standard, 2.0=large)", 1.0, float),
            'enable_ddos': self.get_user_input("Enable DDoS Protection? (y/n)", "y", bool),
            'enable_bastion': self.get_user_input("Enable Azure Bastion? (y/n)", "y", bool),
            'data_transfer_gb': self.get_user_input("Expected data transfer per month (GB)", 500),
            'log_analytics_gb': self.get_user_input("Expected Log Analytics data per month (GB)", 100),
            'app_insights_gb': self.get_user_input("Expected Application Insights data per month (GB)", 50),
            'environment': 'Custom'
        }

        return config

    def calculate_all_costs(self, config):
        """Calculate costs for all components"""
        costs = {}

        # Platform Landing Zone (Hub)
        costs['firewall'] = (self.prices['firewall']['fixed'] +
                           (config['data_transfer_gb'] * self.prices['firewall']['data_processing_per_gb']))

        costs['bastion'] = self.prices['bastion_standard'] if config['enable_bastion'] else 0
        costs['ddos'] = self.prices['ddos_protection'] if config['enable_ddos'] else 0
        costs['public_ips'] = self.prices['public_ip_standard'] * 3  # Firewall, Bastion, App Gateway
        costs['vnet_peering'] = config['data_transfer_gb'] * self.prices['vnet_peering_per_gb']
        costs['log_analytics'] = config['log_analytics_gb'] * self.prices['log_analytics_per_gb']

        # Application Landing Zone (Spoke)
        costs['app_gateway'] = (self.prices['app_gateway_v2']['fixed'] +
                              (self.prices['app_gateway_v2']['compute_unit_hour'] * 24 * 30 * 10))  # Avg 10 compute units
        costs['internal_lb'] = self.prices['internal_lb']

        # Compute Resources
        total_vms = (config['frontend_vms_per_zone'] + config['backend_vms_per_zone']) * config['zones']
        costs['vms'] = total_vms * self.prices['vm_d2s_v3'] * config['vm_size_multiplier']
        costs['storage'] = total_vms * self.prices['premium_ssd_p10']

        # Security Services
        costs['key_vault'] = 3.0 + (10 * self.prices['key_vault_operations_per_10k'])  # Base + operations
        costs['private_endpoints'] = self.prices['private_endpoint']
        costs['private_dns'] = self.prices['private_dns_zone']

        # Monitoring
        costs['app_insights'] = config['app_insights_gb'] * self.prices['app_insights_per_gb']

        # Calculate totals
        costs['hub_total'] = (costs['firewall'] + costs['bastion'] + costs['ddos'] +
                            costs['public_ips'] + costs['vnet_peering'] + costs['log_analytics'])

        costs['spoke_total'] = costs['app_gateway'] + costs['internal_lb']

        costs['compute_total'] = costs['vms'] + costs['storage']

        costs['security_total'] = costs['key_vault'] + costs['private_endpoints'] + costs['private_dns']

        costs['monitoring_total'] = costs['app_insights']

        costs['monthly_total'] = (costs['hub_total'] + costs['spoke_total'] +
                                costs['compute_total'] + costs['security_total'] +
                                costs['monitoring_total'])

        costs['annual_total'] = costs['monthly_total'] * 12

        return costs

    def display_results(self, costs, config):
        """Display cost calculation results"""
        print(f"\n💰 Cost Breakdown for {config['environment']} Environment")
        print("=" * 60)

        print(f"\n📊 Configuration Summary:")
        print(f"  • Availability Zones: {config['zones']}")
        print(f"  • Frontend VMs: {config['frontend_vms_per_zone']} per zone ({config['frontend_vms_per_zone'] * config['zones']} total)")
        print(f"  • Backend VMs: {config['backend_vms_per_zone']} per zone ({config['backend_vms_per_zone'] * config['zones']} total)")
        print(f"  • DDoS Protection: {'✅ Enabled' if config['enable_ddos'] else '❌ Disabled'}")
        print(f"  • Azure Bastion: {'✅ Enabled' if config['enable_bastion'] else '❌ Disabled'}")

        print(f"\n💵 Monthly Cost Breakdown:")
        print("-" * 40)
        print(f"Platform Landing Zone (Hub):")
        print(f"  • Azure Firewall:           ${costs['firewall']:>8.2f}")
        print(f"  • Azure Bastion:            ${costs['bastion']:>8.2f}")
        print(f"  • DDoS Protection:          ${costs['ddos']:>8.2f}")
        print(f"  • Public IP Addresses:      ${costs['public_ips']:>8.2f}")
        print(f"  • VNet Peering:             ${costs['vnet_peering']:>8.2f}")
        print(f"  • Log Analytics:            ${costs['log_analytics']:>8.2f}")
        print(f"  Hub Subtotal:               ${costs['hub_total']:>8.2f}")

        print(f"\nApplication Landing Zone (Spoke):")
        print(f"  • Application Gateway:      ${costs['app_gateway']:>8.2f}")
        print(f"  • Internal Load Balancer:   ${costs['internal_lb']:>8.2f}")
        print(f"  Spoke Subtotal:             ${costs['spoke_total']:>8.2f}")

        print(f"\nCompute Resources:")
        print(f"  • Virtual Machines:         ${costs['vms']:>8.2f}")
        print(f"  • Premium SSD Storage:      ${costs['storage']:>8.2f}")
        print(f"  Compute Subtotal:           ${costs['compute_total']:>8.2f}")

        print(f"\nSecurity Services:")
        print(f"  • Azure Key Vault:          ${costs['key_vault']:>8.2f}")
        print(f"  • Private Endpoints:        ${costs['private_endpoints']:>8.2f}")
        print(f"  • Private DNS Zones:        ${costs['private_dns']:>8.2f}")
        print(f"  Security Subtotal:          ${costs['security_total']:>8.2f}")

        print(f"\nMonitoring & Observability:")
        print(f"  • Application Insights:     ${costs['app_insights']:>8.2f}")
        print(f"  Monitoring Subtotal:        ${costs['monitoring_total']:>8.2f}")

        print(f"\n" + "=" * 40)
        print(f"TOTAL MONTHLY COST:         ${costs['monthly_total']:>8.2f}")
        print(f"TOTAL ANNUAL COST:          ${costs['annual_total']:>8.2f}")
        print(f"" + "=" * 40)

        # Cost per VM breakdown
        total_vms = (config['frontend_vms_per_zone'] + config['backend_vms_per_zone']) * config['zones']
        if total_vms > 0:
            cost_per_vm = costs['monthly_total'] / total_vms
            print(f"\n📈 Additional Metrics:")
            print(f"  • Cost per VM per month:    ${cost_per_vm:>8.2f}")
            print(f"  • Cost per zone per month:  ${costs['monthly_total']/config['zones']:>8.2f}")

    def show_optimization_suggestions(self, costs, config):
        """Show cost optimization suggestions"""
        print(f"\n💡 Cost Optimization Suggestions:")
        print("-" * 40)

        savings = []

        # DDoS Protection optimization
        if config['enable_ddos'] and costs['ddos'] > 0:
            savings.append(("Evaluate DDoS Protection necessity", costs['ddos'],
                          "Consider per-resource protection if organization-wide isn't needed"))

        # Reserved Instances
        vm_savings = costs['vms'] * 0.4  # 40% savings with RIs
        savings.append(("Reserved Instances for VMs", vm_savings,
                      "Save 40-60% with 1-3 year commitments"))

        # Right-sizing
        if config['vm_size_multiplier'] > 1.0:
            rightsizing_savings = costs['vms'] * 0.3
            savings.append(("VM Right-sizing", rightsizing_savings,
                          "Monitor usage and downsize if over-provisioned"))

        # Storage optimization
        storage_savings = costs['storage'] * 0.3
        savings.append(("Storage Optimization", storage_savings,
                      "Use Standard SSD for non-critical workloads"))

        # Show top 3 opportunities
        savings.sort(key=lambda x: x[1], reverse=True)
        for i, (suggestion, potential_saving, description) in enumerate(savings[:3], 1):
            print(f"{i}. {suggestion}")
            print(f"   💰 Potential monthly savings: ${potential_saving:.2f}")
            print(f"   📝 {description}")
            print()

        total_potential_savings = sum(s[1] for s in savings[:3])
        optimized_cost = costs['monthly_total'] - total_potential_savings
        savings_percentage = (total_potential_savings / costs['monthly_total']) * 100

        print(f"🎯 Total Optimization Potential:")
        print(f"  • Current monthly cost:     ${costs['monthly_total']:>8.2f}")
        print(f"  • Potential monthly savings: ${total_potential_savings:>8.2f}")
        print(f"  • Optimized monthly cost:    ${optimized_cost:>8.2f}")
        print(f"  • Potential savings:         {savings_percentage:>6.1f}%")

def main():
    """Main function"""
    try:
        calculator = AzureLandingZoneCostCalculator()
        costs = calculator.calculate_costs()

        print(f"\n📊 Want to save these results? Check COST_ANALYSIS.md for detailed breakdown!")

    except KeyboardInterrupt:
        print("\n\n👋 Cost calculation cancelled. Goodbye!")
        sys.exit(0)
    except Exception as e:
        print(f"\n❌ Error: {str(e)}")
        sys.exit(1)

if __name__ == "__main__":
    main()