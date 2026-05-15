# Module: configuration-management

Implements NIST SP 800-53 controls **CM-2, CM-6, CM-7, CM-8** — baseline configuration, configuration settings, least functionality, and information system component inventory.

## Resources

### `azurerm_subscription_policy_assignment.nist_800_53`
Assigns the built-in **NIST SP 800-53 Rev. 5** policy initiative (900+ controls) to the subscription. This activates the NIST compliance dashboard in Defender for Cloud, giving continuous visibility into how well the environment maps to each NIST control family.

### `azurerm_subscription_policy_assignment.storage_tls`
Enforces a **Deny** effect policy that blocks creation or update of any Storage Account that does not meet TLS 1.2 minimum. Prevents legacy, insecure transport protocols from being used for data in transit (SC-8).

### `azurerm_subscription_policy_assignment.no_public_blob`
Enforces a **Deny** effect policy that prevents enabling public anonymous blob access on any Storage Account. Ensures that stored data cannot be accidentally exposed to the public internet (AC-3).

### `azurerm_subscription_policy_assignment.vm_disk_encryption`
Audits Virtual Machines to verify that temporary disks, caches, and data flows are encrypted. Uses **AuditIfNotExists** to flag non-compliant VMs in Defender for Cloud without blocking deployment (SC-28).

### `azurerm_subscription_policy_assignment.https_only`
Enforces a **Deny** effect policy that blocks App Service / Web Apps from being configured without HTTPS-only mode. Ensures all web traffic uses encrypted transport (SC-8).

### `azurerm_subscription_policy_assignment.sql_auditing`
Audits SQL Servers to confirm that SQL Auditing is enabled on each server. Uses **AuditIfNotExists** to surface non-compliant servers in Defender for Cloud (AU-2).

### `azurerm_subscription_policy_assignment.kv_purge_protection`
Enforces a **Deny** effect policy that prevents Key Vaults from being created or updated without purge protection enabled. This ensures encryption keys and secrets cannot be permanently deleted without a mandatory retention period — a requirement for CMK compliance (SC-12).

### `azurerm_subscription_policy_assignment.mfa_owners`
Audits subscription owner accounts to verify that multi-factor authentication is enabled. Uses **AuditIfNotExists** to surface accounts without MFA in Defender for Cloud (IA-5).

### `azurerm_subscription_policy_assignment.no_rdp_internet`
Enforces a **Deny** effect policy that blocks Network Security Groups from allowing RDP (port 3389) inbound from the public internet. Reduces the attack surface against brute-force and credential-stuffing attacks (SC-7, CM-7).

### `azurerm_security_center_auto_provisioning.mma`
Enables automatic provisioning of the Log Analytics agent (MMA/AMA) to all VMs in the subscription. This ensures security telemetry is collected from every compute resource without manual intervention (CM-8, SI-2).

### `azurerm_security_center_subscription_pricing.defender_server`
Enables Defender for Servers (Standard tier) on the subscription, providing just-in-time VM access, adaptive application controls, file integrity monitoring, and vulnerability assessment for Virtual Machines (RA-5, SI-3).

### `azurerm_security_center_subscription_pricing.defender_storage`
Enables Defender for Storage (Standard tier), which detects anomalous access patterns, malware uploads, and sensitive data exposure on Storage Accounts (RA-5, SI-3).

### `azurerm_security_center_subscription_pricing.defender_sql`
Enables Defender for SQL (Standard tier), which monitors SQL Servers for SQL injection, anomalous access, and misconfiguration (RA-5, SI-3).

### `azurerm_security_center_subscription_pricing.defender_keyvault`
Enables Defender for Key Vault (Standard tier), which detects unusual and potentially harmful attempts to access or exploit Key Vault accounts — such as access from tor exit nodes or suspicious IPs (RA-5).

### `azurerm_security_center_subscription_pricing.defender_arm`
Enables Defender for Azure Resource Manager (Standard tier), which monitors all ARM control-plane operations for suspicious activity like lateral movement, credential theft, and suspicious resource deployments (SI-3, IR-4).
