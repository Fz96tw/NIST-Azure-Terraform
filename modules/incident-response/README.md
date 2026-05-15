# Module: incident-response

Implements NIST SP 800-53 controls **IR-4, IR-5, IR-6, IR-8** — incident handling, incident monitoring, incident reporting, and incident response plan.

## Resources

### `azurerm_sentinel_log_analytics_workspace_onboarding.nist`
Enables **Microsoft Sentinel** (cloud-native SIEM/SOAR) on the existing Log Analytics Workspace. This is the prerequisite for all other Sentinel resources — it activates threat detection, investigation, and automated response capabilities (IR-4, IR-8).

### `azurerm_sentinel_data_connector_azure_active_directory.aad`
Connects Azure Active Directory sign-in and audit logs to Sentinel. This feeds identity-related events (logins, MFA failures, role changes) into the SIEM for threat correlation and detection (IR-5).

### `azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection.mde`
Connects Microsoft Defender for Endpoint alerts into Sentinel. This allows endpoint telemetry and threat detections to be correlated with network and identity signals in a single investigation timeline (IR-4, IR-5).

### `azurerm_sentinel_data_connector_office_365.o365`
Connects Exchange, SharePoint, and Teams activity logs into Sentinel. This enables detection of data exfiltration, phishing campaigns, and insider threats that involve M365 services (IR-5).

### `azurerm_sentinel_alert_rule_scheduled.brute_force`
Scheduled analytics rule that detects **brute-force login attempts** by querying `SigninLogs` for 10 or more failed sign-in attempts from the same IP within a 5-minute window. Creates a High-severity Sentinel incident for immediate investigation (IR-4, IR-5).

### `azurerm_sentinel_alert_rule_scheduled.privileged_account_created`
Scheduled analytics rule that detects when any account is added to a **privileged Azure AD role** (Global Administrator, Security Administrator, or User Access Administrator). Creates a High-severity incident, as unauthorized privilege escalation is a critical indicator of compromise (IR-4, AC-6).

### `azurerm_sentinel_alert_rule_scheduled.data_exfil`
Scheduled analytics rule that detects **potential data exfiltration** from Azure Storage by identifying any IP address that downloads more than 1 GB from blob storage within a 10-minute window. Creates a Medium-severity incident (IR-4, SI-12).

### `azurerm_logic_app_workflow.incident_notify`
Creates an **Azure Logic App** that serves as an automated incident response playbook. It uses a system-assigned managed identity and is triggered by Sentinel via HTTP webhook when a new incident is created. The workflow sends a structured email notification to the security team (IR-6, IR-8).

### `azurerm_logic_app_trigger_http_request.sentinel_trigger`
Defines the HTTP webhook trigger on the Logic App that Sentinel calls when firing the automation rule. The schema validates the incoming incident payload (incidentId, severity, title, description, status) before the workflow executes (IR-6).

### `azurerm_logic_app_action_http.notify_security_team`
Defines the action within the Logic App that POSTs the incident details (severity, description) to the configured email/webhook endpoint, notifying the security team of the new incident in near-real-time (IR-6).

### `azurerm_sentinel_automation_rule.auto_notify`
Creates a Sentinel Automation Rule that automatically triggers the Logic App playbook for any incident with **High** or **Critical** severity. This ensures high-risk incidents are immediately escalated to the security team without requiring manual triage (IR-4, IR-6, IR-8).

### `data.azurerm_client_config.current`
Reads the current Terraform deployer's tenant ID, required by the automation rule to reference the Logic App playbook across the correct tenant.
