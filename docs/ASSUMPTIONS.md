# Assumptions – Coalfire Azure Technical Challenge

These assumptions will be used during implementation and documented in the final README.

---

## Network
- **Subnet CIDR assignment:** Web = `10.0.0.0/24`, Application = `10.0.1.0/24`, Management = `10.0.2.0/24`, Backend = `10.0.3.0/24`.
- **Application and Backend subnets:** No VMs or resources in this PoC; subnets exist for segmentation only.

## Access and Security
- **Management VM SSH:** Restricted to a **single IP address or small CIDR** (e.g. home/office) provided via Terraform variable; no `0.0.0.0/0`.
- **Storage account:** “Only accessible to the VM in the Management subnet” is implemented via **storage account network rules** (VNet rule for Management subnet, default Deny). An operator IP rule (/24) is included so Terraform can create the storage containers from the operator's machine. No private endpoint in this PoC.

## Compute
- **Linux distro:** Ubuntu 22.04 LTS (or 20.04) for all 3 VMs unless otherwise specified.
- **VM size:** Standard_B2s (or similar) for all; cost-conscious and sufficient for PoC.
- **Apache:** Installed via Azure VM custom script extension (or cloud-init) so it is scripted and repeatable.

## Storage and Backend
- **Terraform state:** May be local for initial PoC, or stored in the same storage account in container `terraformstate`; if remote, bootstrap steps (create RG + storage + container) may allow your IP or “Allow Azure services” temporarily for first apply, then lock down to Management subnet.
- **Container `weblogs`:** Created empty; no automated log shipping in PoC unless we add it later.

## Azure Environment
- **Subscription:** Single subscription; region chosen via variable (e.g. East US).
- **Permissions:** User running Terraform has at least **Contributor** on the subscription or target resource group.
- **Azure CLI:** Already logged in (`az login`) and subscription set before running Terraform.

## Module selection (Coalfire vs community)
- **Coalfire open source first:** Use Coalfire Terraform modules for every capability they offer. If Coalfire does not have a module for a given need, use **Terraform community modules**; use native `azurerm` only when no suitable module exists.
- **terraform-azurerm-vnet:** Used for VNet and subnets; optional inputs (e.g. `diag_log_analytics_id`, private DNS) left null/empty or minimal for PoC.
- **Other resources:** Where Coalfire has no module, use Terraform community modules (e.g. Terraform Registry) for NSG, storage, LB, VM where available; otherwise `azurerm` resources.

