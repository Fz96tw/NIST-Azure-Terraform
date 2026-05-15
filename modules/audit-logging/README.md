# Module: audit-logging

Implements NIST SP 800-53 controls **AU-2, AU-3, AU-6, AU-9, AU-12** — event logging, log content, audit review, protection of audit information, and audit generation.

## Resources

### `azurerm_log_analytics_workspace.nist`
Creates a Log Analytics Workspace that acts as the central log aggregation store for the subscription. All diagnostic logs, activity logs, and security events are routed here. The retention period is configurable to meet compliance requirements.

### `random_id.suffix`
Generates a random suffix to ensure globally unique names for the Log Analytics Workspace and Storage Account.

### `azurerm_storage_account.audit_logs`
Creates a geo-redundant (GRS) Storage Account for long-term archival of audit logs. Configured with TLS 1.2 minimum, no public blob access, 30-day soft delete, and blob versioning — satisfying NIST requirements for audit log integrity and protection (AU-9). Network access is restricted to a specific subnet when one is provided.

### `azurerm_monitor_diagnostic_setting.activity_log`
Routes all Azure subscription-level Activity Log categories (Administrative, Security, ServiceHealth, Alert, Recommendation, Policy, Autoscale, ResourceHealth) to both the Log Analytics Workspace and the archive Storage Account. This ensures a complete audit trail of every control-plane action taken in the subscription (AU-2, AU-12).

### `azurerm_monitor_action_group.security_alerts`
Defines an Action Group that delivers email notifications to a configurable list of security recipients when an alert fires. This is the notification backbone for all activity log alerts below.

### `azurerm_monitor_activity_log_alert.key_vault_operations`
Fires when a Key Vault write or delete operation succeeds. Key Vault holds secrets and encryption keys, so any mutation is a high-risk event that warrants immediate review (AU-6).

### `azurerm_monitor_activity_log_alert.policy_changes`
Fires when an Azure Policy assignment is written. Unauthorized policy changes could disable compliance controls, making this alert critical for detecting configuration drift (CM-6 / AU-6).

### `azurerm_monitor_activity_log_alert.rbac_changes`
Fires when an RBAC role assignment is created. Unexpected privilege escalation is one of the primary indicators of compromise or insider threat (AC-6 / AU-6).

### `azurerm_monitor_activity_log_alert.security_center`
Fires on any Error-level Security category event in the Activity Log, which includes high-severity Defender for Cloud findings (AU-6, IR-4).

### `azurerm_security_center_contact.nist`
Registers a security contact in Defender for Cloud so that Microsoft sends alert notifications and security recommendations directly to the designated security team email address (IR-6).
