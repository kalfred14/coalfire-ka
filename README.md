# Coalfire Azure Technical Challenge – Solution

**Proof-of-concept Azure environment:** single VNet with four subnets, web tier (2 VMs in an Availability Set behind a Load Balancer with Apache), management VM, and a GRS storage account restricted to the management subnet.

---

## Solution Overview

- **Network:** One VNet (`10.0.0.0/16`) with four /24 subnets: Web, Application, Management, Backend. Implemented using [Coalfire terraform-azurerm-vnet](https://github.com/Coalfire-CF/terraform-azurerm-vnet) (ref v1.1.0).
- **Compute:** Two Linux VMs (Ubuntu 22.04) in an Availability Set in the Web subnet with Apache installed via Azure Custom Script extension; one Linux VM in the Management subnet. NSGs restrict SSH and web traffic as specified.
- **Supporting:** One Standard Load Balancer directing web traffic to the two Web VMs; one GRS storage account with containers `terraformstate` and `weblogs`, accessible from the Management subnet and (for Terraform/operator) the allowed SSH source IP range.

See [Architecture diagram](docs/screenshots/Architecturediagram.png) and [Design decisions](docs/DESIGN_DECISIONS.md) for details.

---

## Deployed Resources

*Values below reflect a successful deployment. Re-run `terraform output` in `terraform/` for your run.*

### Resource Group
| Name |
|------|
| `coalfire-poc-rg` |

### Virtual Network & Subnets
| Resource | Name | Address space |
|----------|------|----------------|
| VNet | `coalfire-poc-vnet` | `10.0.0.0/16` |
| Subnet | `web` | `10.0.0.0/24` |
| Subnet | `application` | `10.0.1.0/24` |
| Subnet | `management` | `10.0.2.0/24` |
| Subnet | `backend` | `10.0.3.0/24` |

### Network Security Groups
| Name | Subnet | Purpose |
|------|--------|---------|
| `coalfire-poc-web-nsg` | web | SSH from Management subnet; HTTP from Load Balancer only |
| `coalfire-poc-mgmt-nsg` | management | SSH from allowed IP/CIDR only |

### Load Balancer
| Resource | Name / value |
|----------|------------------|
| Load balancer | `coalfire-poc-lb` |
| Public IP | `coalfire-poc-lb-pip` |
| **Public IP address** | **104.211.51.180** |
| **Web URL** | **http://104.211.51.180** |

### Virtual Machines
| Role | VM name | Private IP | Public IP | Notes |
|------|---------|------------|-----------|--------|
| Management | `coalfire-poc-mgmt-vm` | 10.0.2.4 | **20.115.32.125** | SSH from allowed IP only |
| Web (AS) | `coalfire-poc-web-vm-1` | **10.0.0.5** | — | Apache; no public IP |
| Web (AS) | `coalfire-poc-web-vm-2` | **10.0.0.4** | — | Apache; no public IP |

**Availability set:** `coalfire-poc-web-as` (Web VMs).

### Storage Account
| Resource | Name / value |
|----------|------------------|
| Storage account | `coalfirepocsfz83nm7` |
| Redundancy | GRS |
| Containers | `terraformstate`, `weblogs` |
| Primary blob endpoint | `https://coalfirepocsfz83nm7.blob.core.windows.net/` |

### Key Commands (with deployed IPs)
- **SSH to Management VM (from your allowed IP):**  
  `ssh -A azureuser@20.115.32.125`  
  *(Use `-A` for agent forwarding so you can SSH from the Management VM to the Web VMs.)*
- **From Management VM → Web VM 1:**  
  `ssh azureuser@10.0.0.5`
- **From Management VM → Web VM 2:**  
  `ssh azureuser@10.0.0.4`
- **Verify Apache on a Web VM (after SSH):**  
  `curl -s http://localhost` or `systemctl status apache2`
- **Access web tier in browser:**  
  http://104.211.51.180

---

## Deployment Instructions

### Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.1 (tested with 1.2.x; provider azurerm ~> 4.0).
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) installed and logged in: `az login`; set subscription: `az account set --subscription "<id>"`.
- SSH key pair for VM access. You will provide the path to your **public** key.
- The single IP or CIDR allowed to SSH to the Management VM (e.g. your home/office IP).

### Steps

1. **Clone the repository** (or use this directory).
2. **Configure variables:** Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars` and set:
   - `allowed_ssh_source_address_prefix` – your IP or CIDR for Management VM SSH (e.g. `"1.2.3.4/32"`).
   - `ssh_public_key_path` – full path to your SSH public key (e.g. `C:\Users\You\.ssh\id_rsa.pub` or `~/.ssh/id_rsa.pub`).
   - Optionally `location`, `resource_prefix`, `subscription_id`.
3. **Bootstrap (required first):** The Coalfire VNet module looks up the resource group by name, so the RG (and Log Analytics workspace) must exist before the rest of the stack. Run once:
   ```bash
   cd terraform
   terraform init
   terraform apply -target=azurerm_resource_group.main -target=azurerm_log_analytics_workspace.main
   ```
   Approve with `yes` when prompted.
4. **Deploy the rest:**
   ```bash
   terraform plan -out=tfplan
   terraform apply tfplan
   ```
5. **Post-deploy:** From the allowed IP, SSH to the Management VM with agent forwarding (so you can SSH from it to the Web VMs):
   ```bash
   ssh -A azureuser@<management_vm_public_ip>
   ```
   From the Management VM, SSH to each Web VM (e.g. `ssh azureuser@10.0.0.5` and `ssh azureuser@10.0.0.4`) and run `curl -s http://localhost` or `systemctl status apache2` to verify Apache. In your browser, open `http://<load_balancer_public_ip>` to hit the web tier.
6. **Screenshots:** Capture SSH to Management VM and Apache on both Web VMs; place in `docs/screenshots/` and link in this README (see [Screenshots](#screenshots-submission) below).

---

## Design Decisions and Assumptions

- **Design decisions:** [docs/DESIGN_DECISIONS.md](docs/DESIGN_DECISIONS.md)
- **Assumptions:** [docs/ASSUMPTIONS.md](docs/ASSUMPTIONS.md)

Summary: Coalfire VNet module first; Terraform community or `azurerm` where Coalfire has no module. Single IP/CIDR for Management SSH; storage locked to Management subnet via firewall; Apache via VM Custom Script extension; Standard Load Balancer with HTTP probe on port 80.

---

## Challenges and Solutions

Problems encountered during deployment and how they were resolved:

| Challenge | Solution |
|-----------|----------|
| Coalfire VNet module uses a data source for the resource group; plan failed with “Resource Group … was not found.” | **Bootstrap:** Run a targeted apply first to create the RG and Log Analytics workspace: `terraform apply -target=azurerm_resource_group.main -target=azurerm_log_analytics_workspace.main`. Then run full plan/apply. |
| Ubuntu image not found via `azurerm_platform_image` (offer/sku/version). | Use **source_image_reference** on the Linux VMs with explicit publisher/offer/sku/version (e.g. Canonical, ubuntu-22_04-lts, server, 22.04.202512181) instead of the data source. |
| Storage container creation returned 403: Terraform runs from the operator’s machine, but storage network rules allowed only the Management subnet. | Add an **IP rule** for the operator (derived from `allowed_ssh_source_address_prefix`) so Terraform can create the containers. Azure storage `ip_rules` require prefix length 0–30, so a /24 containing the operator IP is used. |
| SSH from Management VM to Web VMs failed with “Permission denied (publickey).” | The private key lives on the operator’s machine. Use **SSH agent forwarding:** connect with `ssh -A azureuser@<management_vm_public_ip>` so the Management VM can use the forwarded agent to authenticate to the Web VMs. |

---

## Evaluation Criteria

A mapping of this solution to the challenge’s evaluation criteria (code quality, security, architecture, documentation, problem-solving) is in [docs/EVALUATION-CRITERIA.md](docs/EVALUATION-CRITERIA.md).

---

## References

- [docs/REFERENCES.md](docs/REFERENCES.md) – Coalfire modules, Terraform Registry, and Azure documentation links.

---

## Screenshots (Submission)

- [Successful SSH connection to Management VM](docs/screenshots/successful%20SSH%20connection%20to%20management%20VM.png)
- [Apache running on Web VM 2](docs/screenshots/Screenshots%20of%20Apache%20running%20on%20VM%202.png)
- [Apache running on both AS VMs](docs/screenshots/Screenshots%20of%20Apache%20running%20on%20both%20AS%20VM-%201.png)


## Repository Layout

- `terraform/` – Terraform configuration (Coalfire VNet module, NSGs, storage, load balancer, compute). Run `terraform output` here for current IPs and endpoints after deploy.
- `docs/` – Architecture diagram ([screenshots/Architecture diagram.png](docs/screenshots/Architecturediagram.png)), assumptions, design decisions, deployment order, evaluation criteria alignment, references, screenshots.
