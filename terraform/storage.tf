# Storage account: GRS, accessible from Management subnet + operator IP (for Terraform and access)
# Containers: terraformstate, weblogs
# Azure storage ip_rules require prefix length 0-30 (no /31 or /32). Use a /24 that contains the operator IP.
locals {
  storage_allowed_ip = "${join(".", slice(split(".", cidrhost(var.allowed_ssh_source_address_prefix, 0)), 0, 3))}.0/24"
}

resource "random_string" "storage_suffix" {
  length  = 8
  special = false
  upper   = false
}

resource "azurerm_storage_account" "main" {
  name                     = replace("${var.resource_prefix}${random_string.storage_suffix.result}", "-", "")
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "GRS"
  min_tls_version          = "TLS1_2"

  # Allow Management subnet + operator IP (so Terraform can create containers and you can access from your machine)
  network_rules {
    default_action              = "Deny"
    bypass                      = ["AzureServices"]
    virtual_network_subnet_ids  = [module.vnet.vnet_subnets["management"]]
    ip_rules                    = [local.storage_allowed_ip]
  }

  tags = var.tags
}

resource "azurerm_storage_container" "terraformstate" {
  name                  = "terraformstate"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "weblogs" {
  name                  = "weblogs"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}
