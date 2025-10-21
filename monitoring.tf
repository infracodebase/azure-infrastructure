#####################################
# MONITORING AND OBSERVABILITY
#####################################

# Diagnostic Settings for Key Vault
resource "azurerm_monitor_diagnostic_setting" "key_vault" {
  name               = "key-vault-diagnostics"
  target_resource_id = azurerm_key_vault.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "AuditEvent"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  metric {
    category = "AllMetrics"
    enabled  = true

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  depends_on = [azurerm_log_analytics_workspace.main]
}

# Diagnostic Settings for Application Gateway
resource "azurerm_monitor_diagnostic_setting" "app_gateway" {
  name               = "app-gateway-diagnostics"
  target_resource_id = azurerm_application_gateway.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "ApplicationGatewayAccessLog"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "ApplicationGatewayPerformanceLog"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "ApplicationGatewayFirewallLog"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  metric {
    category = "AllMetrics"
    enabled  = true

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

# Diagnostic Settings for Load Balancer
resource "azurerm_monitor_diagnostic_setting" "load_balancer" {
  name               = "load-balancer-diagnostics"
  target_resource_id = azurerm_lb.backend.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "LoadBalancerAlertEvent"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "LoadBalancerProbeHealthStatus"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  metric {
    category = "AllMetrics"
    enabled  = true

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

# Diagnostic Settings for Network Security Groups
resource "azurerm_monitor_diagnostic_setting" "frontend_nsg" {
  name               = "frontend-nsg-diagnostics"
  target_resource_id = azurerm_network_security_group.frontend.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "NetworkSecurityGroupEvent"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "NetworkSecurityGroupRuleCounter"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "backend_nsg" {
  name               = "backend-nsg-diagnostics"
  target_resource_id = azurerm_network_security_group.backend.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "NetworkSecurityGroupEvent"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "NetworkSecurityGroupRuleCounter"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

# Diagnostic Settings for Virtual Networks
resource "azurerm_monitor_diagnostic_setting" "hub_vnet" {
  name               = "hub-vnet-diagnostics"
  target_resource_id = azurerm_virtual_network.hub.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  metric {
    category = "AllMetrics"
    enabled  = true

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "spoke_vnet" {
  name               = "spoke-vnet-diagnostics"
  target_resource_id = azurerm_virtual_network.spoke.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  metric {
    category = "AllMetrics"
    enabled  = true

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

# Diagnostic Settings for Azure Firewall
resource "azurerm_monitor_diagnostic_setting" "firewall" {
  name               = "firewall-diagnostics"
  target_resource_id = azurerm_firewall.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "AzureFirewallApplicationRule"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "AzureFirewallNetworkRule"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  enabled_log {
    category = "AzureFirewallDnsProxy"

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }

  metric {
    category = "AllMetrics"
    enabled  = true

    retention_policy {
      enabled = true
      days    = var.log_retention_days
    }
  }
}

#####################################
# ALERTS AND METRICS
#####################################

# Action Group for notifications
resource "azurerm_monitor_action_group" "main" {
  name                = "${var.organization_name}-alerts-${var.environment}"
  resource_group_name = azurerm_resource_group.hub.name
  short_name          = "alerts"

  email_receiver {
    name          = "admin-email"
    email_address = "admin@${var.organization_name}.com" # Update this
  }

  tags = var.tags
}

# CPU Alert for Frontend VMSS
resource "azurerm_monitor_metric_alert" "frontend_cpu" {
  name                = "frontend-high-cpu-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  scopes              = [azurerm_linux_virtual_machine_scale_set.frontend.id]
  description         = "Alert when frontend CPU usage is high"
  severity           = 2

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachineScaleSets"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80

    dimension {
      name     = "VMName"
      operator = "Include"
      values   = ["*"]
    }
  }

  frequency   = "PT5M"
  window_size = "PT15M"

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = var.tags
}

# CPU Alert for Backend VMSS
resource "azurerm_monitor_metric_alert" "backend_cpu" {
  name                = "backend-high-cpu-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  scopes              = [azurerm_linux_virtual_machine_scale_set.backend.id]
  description         = "Alert when backend CPU usage is high"
  severity           = 2

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachineScaleSets"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  frequency   = "PT5M"
  window_size = "PT15M"

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = var.tags
}

# Application Gateway Response Time Alert
resource "azurerm_monitor_metric_alert" "app_gateway_response_time" {
  name                = "app-gateway-slow-response-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  scopes              = [azurerm_application_gateway.main.id]
  description         = "Alert when Application Gateway response time is high"
  severity           = 2

  criteria {
    metric_namespace = "Microsoft.Network/applicationGateways"
    metric_name      = "ApplicationGatewayTotalTime"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 5000 # 5 seconds
  }

  frequency   = "PT5M"
  window_size = "PT15M"

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = var.tags
}

# Application Gateway Failed Requests Alert
resource "azurerm_monitor_metric_alert" "app_gateway_failed_requests" {
  name                = "app-gateway-failed-requests-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  scopes              = [azurerm_application_gateway.main.id]
  description         = "Alert when Application Gateway has failed requests"
  severity           = 1

  criteria {
    metric_namespace = "Microsoft.Network/applicationGateways"
    metric_name      = "FailedRequests"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 10
  }

  frequency   = "PT5M"
  window_size = "PT15M"

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = var.tags
}

# Load Balancer Health Probe Alert
resource "azurerm_monitor_metric_alert" "load_balancer_health" {
  name                = "load-balancer-unhealthy-${var.environment}"
  resource_group_name = azurerm_resource_group.spoke.name
  scopes              = [azurerm_lb.backend.id]
  description         = "Alert when Load Balancer health probe fails"
  severity           = 1

  criteria {
    metric_namespace = "Microsoft.Network/loadBalancers"
    metric_name      = "VipAvailability"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 90
  }

  frequency   = "PT5M"
  window_size = "PT15M"

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = var.tags
}

#####################################
# DATA COLLECTION RULES
#####################################

# Data Collection Endpoint
resource "azurerm_monitor_data_collection_endpoint" "main" {
  name                          = "${var.organization_name}-dce-${var.environment}-${random_id.suffix.hex}"
  resource_group_name           = azurerm_resource_group.hub.name
  location                     = azurerm_resource_group.hub.location
  kind                         = "Linux"
  public_network_access_enabled = false

  tags = var.tags
}

# Data Collection Rule for VMs
resource "azurerm_monitor_data_collection_rule" "vm_metrics" {
  name                = "${var.organization_name}-dcr-vm-${var.environment}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  kind               = "Linux"

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.main.id
      name                  = "log-analytics-destination"
    }
  }

  data_flow {
    streams      = ["Microsoft-Perf", "Microsoft-Syslog"]
    destinations = ["log-analytics-destination"]
  }

  data_sources {
    performance_counter {
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "\\Processor(_Total)\\% Processor Time",
        "\\Memory\\Available MBytes",
        "\\Network Interface(*)\\Bytes Sent/sec",
        "\\Network Interface(*)\\Bytes Received/sec"
      ]
      name = "performance-counters"
    }

    syslog {
      facility_names = ["auth", "authpriv", "daemon", "kern", "mail", "news", "syslog", "user", "uucp", "local0", "local1", "local2", "local3", "local4", "local5", "local6", "local7"]
      log_levels     = ["Critical", "Alert", "Emergency", "Error", "Warning"]
      name           = "syslog"
      streams        = ["Microsoft-Syslog"]
    }
  }

  tags = var.tags
}

# Associate Data Collection Rule with Frontend VMSS
resource "azurerm_monitor_data_collection_rule_association" "frontend" {
  name                    = "frontend-dcra"
  target_resource_id      = azurerm_linux_virtual_machine_scale_set.frontend.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.vm_metrics.id
}

# Associate Data Collection Rule with Backend VMSS
resource "azurerm_monitor_data_collection_rule_association" "backend" {
  name                    = "backend-dcra"
  target_resource_id      = azurerm_linux_virtual_machine_scale_set.backend.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.vm_metrics.id
}

#####################################
# WORKBOOKS FOR MONITORING
#####################################

# Azure Workbook for comprehensive monitoring
resource "azurerm_application_insights_workbook" "main" {
  name                = "${var.organization_name}-monitoring-workbook-${var.environment}"
  resource_group_name = azurerm_resource_group.hub.name
  location           = azurerm_resource_group.hub.location
  display_name       = "Azure Landing Zone Monitoring Dashboard"
  source_id          = azurerm_application_insights.main.id

  data_json = jsonencode({
    "version" = "Notebook/1.0",
    "items" = [
      {
        "type" = 3,
        "content" = {
          "version" = "KqlItem/1.0",
          "query" = "requests | summarize count() by bin(timestamp, 5m) | render timechart",
          "size" = 0,
          "title" = "Request Count Over Time",
          "queryType" = 0,
          "visualization" = "timechart"
        }
      },
      {
        "type" = 3,
        "content" = {
          "version" = "KqlItem/1.0",
          "query" = "Perf | where CounterName == \"% Processor Time\" | summarize avg(CounterValue) by Computer, bin(TimeGenerated, 5m) | render timechart",
          "size" = 0,
          "title" = "CPU Usage by Server",
          "queryType" = 0,
          "visualization" = "timechart"
        }
      }
    ]
  })

  tags = var.tags
}