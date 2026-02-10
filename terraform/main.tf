# Provider and core resources
# Coalfire Azure Technical Challenge - PoC

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

# Resource group - must exist before Coalfire VNet module (it uses data source)
resource "azurerm_resource_group" "main" {
  name     = "${var.resource_prefix}-rg"
  location = var.location
  tags     = var.tags
}

# Log Analytics workspace - required by Coalfire terraform-azurerm-vnet for diagnostics
resource "azurerm_log_analytics_workspace" "main" {
  name                = "${var.resource_prefix}-law"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}
