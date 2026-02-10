# Compute: 2 Linux VMs in Availability Set (Web subnet), 1 Linux VM (Management subnet)
# Web VMs: no public IP; Apache installed via custom script extension
# Management VM: public IP for SSH from allowed CIDR only
# Using source_image_reference (explicit offer/sku/version) to avoid platform_image API issues.

# ---------- Availability Set for Web VMs ----------
resource "azurerm_availability_set" "web" {
  name                        = "${var.resource_prefix}-web-as"
  location                    = azurerm_resource_group.main.location
  resource_group_name         = azurerm_resource_group.main.name
  platform_fault_domain_count  = 2
  platform_update_domain_count = 2
  tags                        = var.tags
}

# ---------- Web tier: 2 NICs (no public IP), 2 VMs ----------
resource "azurerm_network_interface" "web" {
  count               = 2
  name                = "${var.resource_prefix}-web-nic-${count.index + 1}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = module.vnet.vnet_subnets["web"]
    private_ip_address_allocation = "Dynamic"
  }

  tags = var.tags
}

resource "azurerm_network_interface_backend_address_pool_association" "web" {
  count                   = 2
  network_interface_id    = azurerm_network_interface.web[count.index].id
  ip_configuration_name   = "internal"
  backend_address_pool_id = azurerm_lb_backend_address_pool.web.id
}

resource "azurerm_linux_virtual_machine" "web" {
  count                           = 2
  name                            = "${var.resource_prefix}-web-vm-${count.index + 1}"
  location                        = azurerm_resource_group.main.location
  resource_group_name             = azurerm_resource_group.main.name
  size                            = var.vm_size
  availability_set_id             = azurerm_availability_set.web.id
  admin_username                  = var.vm_admin_username
  disable_password_authentication = true
  network_interface_ids            = [azurerm_network_interface.web[count.index].id]

  admin_ssh_key {
    username   = var.vm_admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = var.ubuntu_offer
    sku       = var.ubuntu_sku
    version   = var.ubuntu_version
  }

  tags = var.tags
}

# Apache install script (custom script extension) (runs as custom script extension)
resource "azurerm_virtual_machine_extension" "apache_web" {
  count                = 2
  name                 = "install-apache"
  virtual_machine_id   = azurerm_linux_virtual_machine.web[count.index].id
  publisher            = "Microsoft.Azure.Extensions"
  type                 = "CustomScript"
  type_handler_version = "2.1"

  settings = jsonencode({
    commandToExecute = "apt-get update && apt-get install -y apache2 && systemctl enable apache2 && systemctl start apache2 && echo '<h1>Web VM ${count.index + 1}</h1>' > /var/www/html/index.html"
  })
}

# ---------- Management VM: 1 NIC with public IP ----------
resource "azurerm_public_ip" "mgmt" {
  name                = "${var.resource_prefix}-mgmt-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_network_interface" "mgmt" {
  name                = "${var.resource_prefix}-mgmt-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = module.vnet.vnet_subnets["management"]
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.mgmt.id
  }

  tags = var.tags
}

resource "azurerm_linux_virtual_machine" "mgmt" {
  name                            = "${var.resource_prefix}-mgmt-vm"
  location                        = azurerm_resource_group.main.location
  resource_group_name             = azurerm_resource_group.main.name
  size                            = var.vm_size
  admin_username                  = var.vm_admin_username
  disable_password_authentication = true
  network_interface_ids            = [azurerm_network_interface.mgmt.id]

  admin_ssh_key {
    username   = var.vm_admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = var.ubuntu_offer
    sku       = var.ubuntu_sku
    version   = var.ubuntu_version
  }

  tags = var.tags
}
