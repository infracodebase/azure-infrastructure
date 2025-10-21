#####################################
# APPLICATION GATEWAY WITH WAF
#####################################

# Public IP for Application Gateway
resource "azurerm_public_ip" "app_gateway" {
  name                = "${var.organization_name}-appgw-pip-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  allocation_method   = "Static"
  sku                = "Standard"
  zones              = ["1", "2", "3"]

  tags = var.tags
}

# Web Application Firewall Policy
resource "azurerm_web_application_firewall_policy" "main" {
  name                = "${var.organization_name}-wafpolicy-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location

  policy_settings {
    enabled                     = true
    mode                       = "Prevention"
    request_body_check         = true
    file_upload_limit_in_mb    = 100
    max_request_body_size_in_kb = 128
  }

  managed_rules {
    exclusion {
      match_variable          = "RequestHeaderNames"
      selector_match_operator = "Equals"
      selector                = "x-company-secret-header"
    }

    exclusion {
      match_variable          = "RequestCookieNames"
      selector_match_operator = "Equals"
      selector                = "too-tasty"
    }

    managed_rule_set {
      type    = "OWASP"
      version = "3.2"

      rule_group_override {
        rule_group_name = "REQUEST-920-PROTOCOL-ENFORCEMENT"

        rule {
          id      = "920300"
          enabled = true
          action  = "Log"
        }

        rule {
          id      = "920440"
          enabled = true
          action  = "Block"
        }
      }
    }
  }

  tags = var.tags
}

# Application Gateway
resource "azurerm_application_gateway" "main" {
  name                = "${var.organization_name}-appgw-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  enable_http2        = true
  zones              = ["1", "2", "3"]

  # WAF Configuration
  firewall_policy_id = azurerm_web_application_firewall_policy.main.id

  sku {
    name     = "WAF_v2"
    tier     = "WAF_v2"
    capacity = 2
  }

  # Autoscaling Configuration
  autoscale_configuration {
    min_capacity = 2
    max_capacity = 10
  }

  gateway_ip_configuration {
    name      = "app-gateway-ip-config"
    subnet_id = azurerm_subnet.app_gateway.id
  }

  frontend_port {
    name = "http-port"
    port = 80
  }

  frontend_port {
    name = "https-port"
    port = 443
  }

  frontend_ip_configuration {
    name                 = "frontend-ip-config"
    public_ip_address_id = azurerm_public_ip.app_gateway.id
  }

  # Backend Pool for Frontend VMs
  backend_address_pool {
    name = "frontend-backend-pool"
  }

  # Health Probe for Frontend
  probe {
    name                                      = "frontend-health-probe"
    protocol                                  = "Http"
    path                                      = "/health"
    host                                      = "127.0.0.1"
    interval                                  = 30
    timeout                                   = 20
    unhealthy_threshold                       = 3
    pick_host_name_from_backend_http_settings = false

    match {
      status_code = ["200"]
    }
  }

  # Backend HTTP Settings
  backend_http_settings {
    name                                = "frontend-http-settings"
    cookie_based_affinity              = "Disabled"
    path                               = ""
    port                               = 80
    protocol                           = "Http"
    request_timeout                    = 60
    probe_name                         = "frontend-health-probe"
    pick_host_name_from_backend_address = false

    connection_draining {
      enabled           = true
      drain_timeout_sec = 300
    }
  }

  # HTTP Listener
  http_listener {
    name                           = "http-listener"
    frontend_ip_configuration_name = "frontend-ip-config"
    frontend_port_name             = "http-port"
    protocol                       = "Http"
  }

  # Request Routing Rule
  request_routing_rule {
    name                       = "http-routing-rule"
    rule_type                  = "Basic"
    http_listener_name         = "http-listener"
    backend_address_pool_name  = "frontend-backend-pool"
    backend_http_settings_name = "frontend-http-settings"
    priority                   = 100
  }

  # Redirect HTTP to HTTPS configuration can be added here
  # redirect_configuration {
  #   name                 = "http-to-https-redirect"
  #   redirect_type        = "Permanent"
  #   target_listener_name = "https-listener"
  # }

  depends_on = [azurerm_public_ip.app_gateway]

  tags = var.tags
}

#####################################
# INTERNAL LOAD BALANCER (Backend)
#####################################

# Internal Load Balancer for Backend VMs
resource "azurerm_lb" "backend" {
  name                = "${var.organization_name}-backend-lb-${var.environment}-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.spoke.name
  location           = azurerm_resource_group.spoke.location
  sku                = "Standard"

  frontend_ip_configuration {
    name                          = "internal-frontend-ip"
    subnet_id                     = azurerm_subnet.backend.id
    private_ip_address_allocation = "Dynamic"
    zones                        = ["1", "2", "3"]
  }

  tags = var.tags
}

# Backend Address Pool
resource "azurerm_lb_backend_address_pool" "backend" {
  loadbalancer_id = azurerm_lb.backend.id
  name            = "backend-address-pool"
}

# Health Probe for Backend Load Balancer
resource "azurerm_lb_probe" "backend" {
  loadbalancer_id = azurerm_lb.backend.id
  name            = "backend-health-probe"
  port            = 8080
  protocol        = "Http"
  request_path    = "/health"
  interval_in_seconds = 15
  number_of_probes    = 2
}

# Load Balancing Rule
resource "azurerm_lb_rule" "backend" {
  loadbalancer_id                = azurerm_lb.backend.id
  name                          = "backend-lb-rule"
  protocol                      = "Tcp"
  frontend_port                 = 8080
  backend_port                  = 8080
  frontend_ip_configuration_name = "internal-frontend-ip"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.backend.id]
  probe_id                      = azurerm_lb_probe.backend.id
  enable_floating_ip            = false
  idle_timeout_in_minutes       = 15
  enable_tcp_reset              = true
  disable_outbound_snat         = true
}