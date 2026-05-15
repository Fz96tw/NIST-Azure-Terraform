# Module: encryption

Implements NIST SP 800-53 controls **SC-8, SC-12, SC-13, SC-28** — transmission confidentiality, cryptographic key establishment and management, cryptographic protection, and protection of information at rest.

## Resources

### `data.azurerm_client_config.current`
Reads the identity of the Terraform deployer (client ID, object ID, tenant ID) from the current Azure CLI / service principal context. Used to grant the deployer the Key Vault Administrator role so it can create keys during provisioning.

### `azurerm_key_vault.nist`
Creates a **Premium** tier Azure Key Vault, which uses Hardware Security Modules (HSMs) to protect cryptographic keys. Key features:
- `purge_protection_enabled = true` — prevents permanent deletion without a mandatory retention period, protecting against accidental or malicious key destruction (SC-12)
- `soft_delete_retention_days = 90` — provides a 90-day recovery window
- `enable_rbac_authorization = true` — uses Azure RBAC for access control rather than legacy access policies (AC-3)
- Network ACLs set to `Deny` by default, allowing access only from specified subnets and trusted Azure services (SC-7)

### `random_id.kv`
Generates a random suffix to ensure the Key Vault name is globally unique across Azure.

### `azurerm_role_assignment.kv_admin`
Grants the Terraform deployer the **Key Vault Administrator** role on the Key Vault. This is required to create keys during the initial deployment and should be scoped tightly to the deploying principal (AC-6).

### `azurerm_key_vault_key.disk_encryption`
Creates an **RSA-HSM 4096-bit** customer-managed key (CMK) in the Key Vault for encrypting managed OS and data disks. The rotation policy automatically rotates the key annually and triggers rotation 30 days before expiry, satisfying key lifecycle management requirements (SC-12).

### `azurerm_key_vault_key.storage_encryption`
Creates a separate **RSA-HSM 4096-bit** CMK for encrypting Storage Account data at rest. Keeping disk and storage keys separate limits blast radius if one key is compromised (SC-12, SC-28).

### `azurerm_user_assigned_identity.disk_encryption`
Creates a User-Assigned Managed Identity used by the Disk Encryption Set and the secure Storage Account to authenticate to Key Vault and unwrap encryption keys. Using a managed identity avoids storing credentials in code or configuration (IA-5).

### `azurerm_role_assignment.disk_enc_kv`
Grants the managed identity the **Key Vault Crypto Service Encryption User** role, which is the minimum permission required to wrap and unwrap keys for encryption operations — following the principle of least privilege (AC-6).

### `azurerm_disk_encryption_set.nist`
Creates a Disk Encryption Set that links the managed disk CMK to the managed identity. VMs and managed disks reference this resource to use the CMK instead of the default platform-managed key, ensuring at-rest data on disks is protected by customer-controlled keys (SC-28).

### `azurerm_storage_account.nist_secure`
Provisions a NIST-compliant Storage Account demonstrating all required hardening:
- **CMK encryption** via the storage CMK and managed identity (SC-28)
- **Infrastructure encryption** (double encryption at the hardware layer)
- **TLS 1.2 minimum** and **HTTPS-only** to protect data in transit (SC-8)
- **No public blob access**
- **GRS replication** for data durability
- Network access restricted to a specific subnet when provided (SC-7)

### `azurerm_monitor_diagnostic_setting.key_vault_logs`
Forwards Key Vault `AuditEvent` logs and all metrics to the central Log Analytics Workspace. This ensures every key access, key operation, and policy change is recorded and available for security review (AU-2, AU-9).
