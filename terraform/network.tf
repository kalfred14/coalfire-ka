# VNet and subnets via Coalfire terraform-azurerm-vnet
# 1 VNet 10.0.0.0/16, 4 subnets: Web, Application, Management, Backend (all /24)

module "vnet" {
  source = "git::https://github.com/Coalfire-CF/terraform-azurerm-vnet.git?ref=v1.1.0"

  vnet_name           = "${var.resource_prefix}-vnet"
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.0.0.0/16"]

  subnets = {
    web = {
      address_prefix = "10.0.0.0/24"
      subnet_service_endpoints = ["Microsoft.Storage"]
    }
    application = {
      address_prefix = "10.0.1.0/24"
      subnet_service_endpoints = ["Microsoft.Storage"]
    }
    management = {
      address_prefix = "10.0.2.0/24"
      subnet_service_endpoints = ["Microsoft.Storage"]
    }
    backend = {
      address_prefix = "10.0.3.0/24"
      subnet_service_endpoints = ["Microsoft.Storage"]
    }
  }

  nsg_ids = {
    web         = azurerm_network_security_group.web.id
    management  = azurerm_network_security_group.management.id
  }

  diag_log_analytics_id = azurerm_log_analytics_workspace.main.id
  create_private_dns_zone = false
  core_private_dns_zone_ids = {}

  tags = merge(var.tags, { Function = "Networking" })
}
