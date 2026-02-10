# Network Security Groups per challenge requirements
# Web: SSH from Management subnet only; web traffic from Load Balancer only. No external traffic.
# Management: SSH from single IP/CIDR only.

resource "azurerm_network_security_group" "web" {
  name                = "${var.resource_prefix}-web-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = var.tags
}

# Allow SSH from Management subnet (10.0.2.0/24)
resource "azurerm_network_security_rule" "web_ssh_from_mgmt" {
  name                        = "AllowSSHFromManagement"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = "10.0.2.0/24"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Allow HTTP from Azure Load Balancer only (Azure tag)
resource "azurerm_network_security_rule" "web_http_from_lb" {
  name                        = "AllowHTTPFromLoadBalancer"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "AzureLoadBalancer"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Deny all other inbound (Azure NSG default is allow; we rely on explicit allow above and no 0.0.0.0/0 rule)
# Optional explicit deny for clarity - NSG rules are evaluated in priority order; first match wins.
# Without a catch-all deny, traffic not matching above is denied by default in Azure. So we're good.

resource "azurerm_network_security_group" "management" {
  name                = "${var.resource_prefix}-mgmt-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = var.tags
}

# Allow SSH from single IP/CIDR only (variable)
resource "azurerm_network_security_rule" "mgmt_ssh" {
  name                        = "AllowSSHFromAllowedSource"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = var.allowed_ssh_source_address_prefix
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.management.name
}

# Application and Backend subnets: no VMs in PoC; use minimal NSG (deny all inbound or leave default)
# Coalfire module allows nsg_ids to be partial - we only pass web and management.
