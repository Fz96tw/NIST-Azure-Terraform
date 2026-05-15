# NIST 800-53 Compliance on Azure — Terraform

End-to-end Terraform implementation of **NIST SP 800-53 Rev. 5** controls on Azure using Microsoft Defender for Cloud.

---

## Architecture Overview

```
nist-azure-terraform/
├── main.tf                          # Root module — orchestrates all 6 control modules
├── variables.tf                     # Input variables
├── locals.tf                        # Common tags
├── outputs.tf                       # Key resource outputs
├── environments/
│   └── prod/terraform.tfvars        # Production variable values
└── modules/
    ├── access-control/              # NIST AC, IA controls
    ├── audit-logging/               # NIST AU controls
    ├── encryption/                  # NIST SC controls
    ├── configuration-management/    # NIST CM controls
    ├── networking/                  # NIST SC-7, AC-4 controls
    ├── vulnerability-management/    # NIST RA, SI controls
    └── incident-response/           # NIST IR controls
```

---

## NIST Control Coverage

| NIST Family | Controls | Azure Implementation |
|-------------|----------|----------------------|
| **AC** – Access Control | AC-2, AC-3, AC-5, AC-6 | Azure AD Groups, RBAC least-privilege, Conditional Access |
| **IA** – Identification & Auth | IA-2, IA-5 | MFA enforcement, block legacy auth |
| **AU** – Audit & Accountability | AU-2, AU-3, AU-6, AU-9 | Log Analytics, Activity Logs, Monitor Alerts |
| **SC** – System & Comms Protection | SC-7, SC-8, SC-12, SC-13, SC-28 | VNet/subnet isolation, service endpoints, Key Vault (HSM), CMK disk/storage encryption, TLS 1.2+ |
| **CM** – Config Management | CM-2, CM-6, CM-7, CM-8 | Azure Policy (Deny/Audit), NIST 800-53 initiative |
| **RA** – Risk Assessment | RA-3, RA-5 | Defender for Cloud, vulnerability assessment |
| **SI** – System Integrity | SI-2, SI-3 | Defender plans (VMs, Storage, SQL, Containers) |
| **IR** – Incident Response | IR-4, IR-5, IR-6 | Microsoft Sentinel, Analytics Rules, Logic App playbooks |

---

## Prerequisites

| Requirement | Detail |
|-------------|--------|
| Terraform | >= 1.5.0 |
| Azure CLI | Authenticated (`az login`) |
| Azure AD | P1/P2 license (for Conditional Access) |
| Permissions | `Owner` on subscription + `Global Administrator` in Azure AD |

---

## Quick Start

### 1. Authenticate to Azure

```bash
az login
az account set --subscription "<YOUR_SUBSCRIPTION_ID>"
```

### 2. Clone and configure variables

```bash
cp environments/prod/terraform.tfvars terraform.tfvars
# Edit terraform.tfvars — fill in subscription_id, tenant_id, object_id, emails
```

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Preview changes

```bash
terraform plan -var-file="terraform.tfvars"
```

### 5. Apply

```bash
terraform apply -var-file="terraform.tfvars"
```

---

## Module Details

### `access-control`
- Creates **AAD Security Groups** (admins + read-only)
- Assigns **RBAC roles** at subscription scope (Contributor for admins, Reader for read-only)
- Enforces **MFA** via Conditional Access for all users
- **Blocks legacy authentication** protocols
- Requires **compliant/hybrid-joined device** for admins

### `audit-logging`
- Deploys **Log Analytics Workspace** (90-day retention minimum)
- Creates **GRS Storage Account** for long-term log archival
- Streams all **Activity Log categories** → Log Analytics + Storage
- Creates **Monitor Action Group** (email alerts)
- Activity Log Alerts for: Key Vault ops, Policy changes, RBAC changes, Defender findings

### `encryption`
- Deploys **Azure Key Vault Premium** (HSM-backed, purge protection, RBAC auth)
- Generates **RSA-HSM 4096-bit keys** with annual auto-rotation
- Deploys **Disk Encryption Set** (CMK for managed disks)
- Creates sample storage account with **Customer-Managed Keys** + **TLS 1.2+**
- Key Vault audit logs forwarded to Log Analytics

### `configuration-management`
- Assigns **NIST SP 800-53 Rev. 5 Policy Initiative** (900+ controls)
- Individual **Deny** policies: no public blobs, HTTPS-only, no RDP from internet, KV purge protection
- **AuditIfNotExists** policies: disk encryption, SQL auditing, MFA for owners
- Enables **Defender for Cloud** auto-provisioning + Standard plans (VMs, Storage, SQL, Key Vault)

### `networking`
- Deploys a **Virtual Network** with a configurable address space to isolate all NIST-controlled resources
- Creates a dedicated **services subnet** with **Service Endpoints** for `Microsoft.KeyVault` and `Microsoft.Storage`
- Service endpoints are referenced by the `encryption` and `audit-logging` modules to lock Key Vault and Storage Account network ACLs to this subnet only, blocking all public internet access

### `vulnerability-management`
- Enables **Defender for Cloud** plans: Containers, App Services, DNS
- Deploys **Log Analytics solutions**: Security + SecurityCenterFree
- Policy: **DeployIfNotExists** vulnerability assessment agent on all VMs

### `incident-response`
- Enables **Microsoft Sentinel** on Log Analytics workspace
- Connects data connectors: **AAD, Defender for Endpoint, Office 365**
- Scheduled **Analytics Rules**: brute force detection, privileged account creation, data exfiltration
- **Logic App playbook** triggered on Sentinel incident creation → email notification
- **Automation Rule** auto-triggers playbook on High/Critical incidents

---

## Remote State (Recommended for Production)

Uncomment the backend block in `main.tf` and create the storage resources first:

```bash
az group create --name tfstate-rg --location eastus
az storage account create --name tfstateaccount --resource-group tfstate-rg \
  --sku Standard_LRS --min-tls-version TLS1_2
az storage container create --name tfstate --account-name tfstateaccount
```

---

## Important Notes

1. **Break-glass accounts**: Add emergency admin account object IDs to `excluded_users` in the MFA Conditional Access policy to prevent lockout.
2. **Logic App email endpoint**: Replace the placeholder URI in `incident-response/main.tf` with your actual webhook or O365/SendGrid connector.
3. **Vulnerability management module**: The `log_analytics_name` variable must be passed explicitly — update root `main.tf` to pass `module.audit_logging.log_analytics_workspace_name`.
4. **Costs**: Defender Standard plans, Sentinel, and Key Vault Premium incur costs. Review Azure pricing before applying in production.
5. **Policy remediation**: `DeployIfNotExists` and `Modify` policies require a remediation task after assignment — run via Azure Portal or `az policy remediation create`.
