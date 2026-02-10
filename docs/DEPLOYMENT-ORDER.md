# Deployment Order and Tooling

This document reflects the **verified deployment order** used for the Coalfire Azure Technical Challenge. All steps were executed successfully.

---

## Tooling (Local)

| Tool       | Required | Status  | Notes |
|------------|----------|--------|--------|
| Terraform  | Yes      | Ready  | v1.2.8+; provider azurerm ~> 4.0 (required by Coalfire VNet diagnostics module). |
| Git        | Yes      | Ready  | For repo and version control. |
| Azure CLI  | Yes      | Ready  | `az login` and `az account set --subscription "<id>"` before Terraform. |

---

## Deployment Order (As Executed)

### Phase 1

The Coalfire VNet module uses a **data source** to look up the resource group by name, so the RG (and Log Analytics workspace) must exist before the main stack.

1. **One-time bootstrap apply:**
   ```bash
   cd terraform
   terraform init
   terraform apply -target=azurerm_resource_group.main -target=azurerm_log_analytics_workspace.main
   ```
   Approve with `yes`. This creates `coalfire-poc-rg` and `coalfire-poc-law`.

### Phase 2

2. **Plan and apply the rest:**
   ```bash
   terraform plan -out=tfplan -var="allowed_ssh_source_address_prefix=173.91.52.95/32" -var="ssh_public_key_path=path/to/id_rsa.pub"
   terraform apply tfplan
   ```

   Terraform creates resources in dependency order; no manual ordering needed. Logical creation order:

   | Step | Resources |
   |------|-----------|
   | 1 | Resource group (already exists), random string for storage name |
   | 2 | NSGs (web, management), public IPs (LB, mgmt), availability set |
   | 3 | VNet (Coalfire module), subnets, subnet–NSG associations, VNet diagnostics |
   | 4 | Load balancer, backend pool, probe, rule |
   | 5 | NICs (web x2, mgmt), storage account (GRS + network rules) |
   | 6 | Linux VMs (mgmt, web x2), LB backend associations |
   | 7 | Apache Custom Script extension on both Web VMs |
   | 8 | Storage containers (`terraformstate`, `weblogs`) |

### Storage account note

- The storage account uses **network rules**: default Deny, Management subnet allowed, plus an **IP rule** for the operator (derived from `allowed_ssh_source_address_prefix` as a /24) so Terraform can create the containers from your machine. Azure storage `ip_rules` require prefix length 0–30 (no /31 or /32).
- Containers are created in the same apply once the storage account allows your IP.

---

## Post-Deployment Verification (Verified)

1. **SSH to Management VM** from my allowed IP
   ```bash
   ssh -A azureuser@<management_vm_public_ip>
   ```

2. **From the Management VM**, SSH to each Web VM and verify Apache:
   ```bash
   ssh azureuser@10.0.0.5   # Web VM 1
   curl -s http://localhost
   systemctl status apache2
   ```
   Repeat for `10.0.0.4` (Web VM 2).

3. **Web tier in browser:** `http://<load_balancer_public_ip>` – should serve Apache (e.g. “Web VM 1” or “Web VM 2”).

4. **Screenshots:** Capture SSH to Management VM and Apache on both Web VMs; place in `docs/screenshots/` and link in the main README.

