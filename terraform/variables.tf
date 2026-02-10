variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "eastus"
}

variable "resource_prefix" {
  description = "Prefix for resource names (e.g. coalfire-poc)"
  type        = string
  default     = "coalfire-poc"
}

variable "allowed_ssh_source_address_prefix" {
  description = "Single IP or CIDR allowed to SSH to the Management VM (e.g. your office or home IP)"
  type        = string
}

variable "subscription_id" {
  description = "Azure subscription ID (required for azurerm 4.x when using Azure CLI auth)"
  type        = string
  default     = "008235f6-3e2d-4cab-b303-b0fefcc51847"
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "poc"
    Project     = "coalfire-challenge"
  }
}

# Optional: override for VM admin username
variable "vm_admin_username" {
  description = "Admin username for Linux VMs"
  type        = string
  default     = "azureuser"
}

# Path to SSH public key file - required for VM auth (use -var or tfvars)
variable "ssh_public_key_path" {
  description = "Path to SSH public key file for VM auth (e.g. C:\\Users\\You\\.ssh\\id_rsa.pub or ~/.ssh/id_rsa.pub)"
  type        = string
}

variable "vm_size" {
  description = "VM size for web and management VMs"
  type        = string
  default     = "Standard_B2s"
}

variable "ubuntu_offer" {
  description = "Ubuntu image offer (e.g. ubuntu-22_04-lts or 0001-com-ubuntu-server-jammy)"
  type        = string
  default     = "ubuntu-22_04-lts"
}

variable "ubuntu_sku" {
  description = "Ubuntu image SKU (e.g. server for Gen2)"
  type        = string
  default     = "server"
}

variable "ubuntu_version" {
  description = "Ubuntu image version (e.g. 22.04.202512181 or latest)"
  type        = string
  default     = "22.04.202512181"
}
