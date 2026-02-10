# Design Decisions – Coalfire Azure Technical Challenge

Design choices made for the solution; to be summarized in the main README and referenced here.

---

## 1. Module Strategy
- **Coalfire open source first:** Use Coalfire’s Terraform modules for every capability they offer. If Coalfire does not have a module for something we need, use **Terraform community modules** (Terraform Registry / Hashicorp / community). Use native `azurerm` resources only when no suitable Coalfire or community module exists.
- **Coalfire terraform-azurerm-vnet** is used for the single VNet and four subnets.
- **NSGs, storage, load balancer, VMs:** Coalfire does not provide modules for these in this scope, so we use **Terraform community modules** where available; otherwise `azurerm` resources.
- **Terraform modules:** Required by challenge; satisfied by Coalfire VNet module plus community modules (e.g. for CIDR calculation, storage, load balancer, compute) as needed.

## 2. Network Segmentation
- **Four /24 subnets** as specified; only Web and Management host VMs in this PoC.
- **Web subnet:** No direct Internet; traffic only from Azure Load Balancer and SSH from Management subnet.
- **Management subnet:** Single egress point for operator SSH; restricted to one IP or CIDR.

## 3. Storage Access
- **“Only accessible to the VM in the Management subnet”** implemented via **Azure Storage firewall** with a VNet rule for the Management subnet (default Deny, no public access). An operator IP rule (/24) allows Terraform to create the storage containers from the operator's machine; without it, container creation returns 403. No private endpoint in this PoC.

## 4. Apache Installation
- **Method:** Azure VM Custom Script Extension (or cloud-init) so installation is automated, repeatable, and documented as “scripted” per challenge.
- **Service:** Apache2 on port 80; enabled and started on boot.

## 5. Load Balancer
- **SKU:** Standard (recommended for production-like patterns).
- **Probe:** HTTP on port 80 to match Apache.
- **Backend pool:** The two Web VMs in the Availability Set; no direct public IPs on Web VMs.

## 6. State and Bootstrap
- **Option A:** Local state for simplicity; document in README.
- **Option B:** Remote state in the same storage account (`terraformstate` container); document bootstrap and any temporary network relaxation for first apply.

## 7. Diagram and Documentation
- **Diagram:** Architecture diagram provided as `docs/screenshots/Architecture diagram.png`; linked from README.
- **References:** All Coalfire and Azure docs used are linked in README and in `docs/REFERENCES.md`.
