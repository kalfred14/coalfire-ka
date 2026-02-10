output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "load_balancer_public_ip" {
  description = "Public IP of the Load Balancer (use this to access the web tier)"
  value       = azurerm_public_ip.lb.ip_address
}

output "management_vm_private_ip" {
  description = "Private IP of the Management VM (SSH from allowed CIDR to this if VM has public IP, or via bastion)"
  value       = azurerm_network_interface.mgmt.private_ip_address
}

output "management_vm_public_ip" {
  description = "Public IP of the Management VM (SSH from allowed_ssh_source_address_prefix only)"
  value       = azurerm_public_ip.mgmt.ip_address
}

output "storage_account_name" {
  description = "Name of the storage account (GRS, accessible from Management subnet only)"
  value       = azurerm_storage_account.main.name
}

output "storage_account_primary_blob_endpoint" {
  description = "Primary blob endpoint for the storage account"
  value       = azurerm_storage_account.main.primary_blob_endpoint
}

output "web_vm_1_private_ip" {
  description = "Private IP of the first Web VM"
  value       = azurerm_network_interface.web[0].private_ip_address
}

output "web_vm_2_private_ip" {
  description = "Private IP of the second Web VM"
  value       = azurerm_network_interface.web[1].private_ip_address
}

output "ssh_command_management" {
  description = "Example SSH command to Management VM (replace with your key path and username)"
  value       = "ssh ${var.vm_admin_username}@${azurerm_public_ip.mgmt.ip_address}"
}

output "web_url" {
  description = "URL to test the web tier (Apache behind Load Balancer)"
  value       = "http://${azurerm_public_ip.lb.ip_address}"
}
