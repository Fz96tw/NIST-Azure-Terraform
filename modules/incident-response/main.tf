###############################################################################
# Module: Incident Response (NIST IR-4, IR-5, IR-6, IR-8)
# Implements: Microsoft Sentinel (SIEM), Analytics Rules,
#             Logic App Playbooks for automated response
###############################################################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
  }
}

###############################################################################
# Microsoft Sentinel — Enable on Log Analytics Workspace
###############################################################################
resource "azurerm_sentinel_log_analytics_workspace_onboarding" "nist" {
  workspace_id = var.log_analytics_id
}

###############################################################################
# Sentinel Data Connectors
###############################################################################

# Azure Activity connector
resource "azurerm_sentinel_data_connector_azure_active_directory" "aad" {
  name                       = "nist-sentinel-aad-connector"
  log_analytics_workspace_id = var.log_analytics_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]
}

resource "azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection" "mde" {
  name                       = "nist-sentinel-mde-connector"
  log_analytics_workspace_id = var.log_analytics_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]
}

resource "azurerm_sentinel_data_connector_office_365" "o365" {
  name                       = "nist-sentinel-o365-connector"
  log_analytics_workspace_id = var.log_analytics_id
  depends_on                 = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]

  exchange_enabled   = true
  sharepoint_enabled = true
  teams_enabled      = true
}

###############################################################################
# Sentinel Analytics Rules — Threat Detection
###############################################################################

# Rule 1: Multiple failed login attempts (brute force)
resource "azurerm_sentinel_alert_rule_scheduled" "brute_force" {
  name                       = "nist-rule-brute-force"
  log_analytics_workspace_id = var.log_analytics_id
  display_name               = "NIST IR: Multiple Failed Login Attempts (Brute Force)"
  description                = "Detects 10+ failed sign-in attempts in 5 minutes from the same IP"
  severity                   = "High"
  enabled                    = true
  suppression_duration       = "PT1H"
  suppression_enabled        = false

  query = <<-QUERY
    SigninLogs
    | where ResultType != "0"
    | summarize FailedAttempts = count(), Users = make_set(UserPrincipalName)
        by IPAddress, bin(TimeGenerated, 5m)
    | where FailedAttempts >= 10
    | project TimeGenerated, IPAddress, FailedAttempts, Users
  QUERY

  query_frequency = "PT5M"
  query_period    = "PT10M"

  trigger_operator  = "GreaterThan"
  trigger_threshold = 0

  incident_configuration {
    create_incident = true
    grouping {
      enabled                 = true
      lookback_duration       = "PT1H"
      reopen_closed_incidents  = false
      entity_matching_method  = "AllEntities"
    }
  }

  depends_on = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]
}

# Rule 2: Privileged account created outside change window
resource "azurerm_sentinel_alert_rule_scheduled" "privileged_account_created" {
  name                       = "nist-rule-priv-account"
  log_analytics_workspace_id = var.log_analytics_id
  display_name               = "NIST IR: New Privileged Account Created"
  description                = "Detects creation of accounts added to privileged AAD roles"
  severity                   = "High"
  enabled                    = true

  query = <<-QUERY
    AuditLogs
    | where OperationName == "Add member to role"
    | where TargetResources has "Global Administrator"
        or TargetResources has "Security Administrator"
        or TargetResources has "User Access Administrator"
    | extend Actor = tostring(InitiatedBy.user.userPrincipalName)
    | project TimeGenerated, Actor, TargetResources, OperationName
  QUERY

  query_frequency = "PT15M"
  query_period    = "PT15M"
  trigger_operator  = "GreaterThan"
  trigger_threshold = 0

  incident_configuration {
    create_incident = true
    grouping {
      enabled                = true
      lookback_duration      = "PT1H"
      reopen_closed_incidents = true
      entity_matching_method = "AllEntities"
    }
  }

  depends_on = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]
}

# Rule 3: Data exfiltration — large storage download
resource "azurerm_sentinel_alert_rule_scheduled" "data_exfil" {
  name                       = "nist-rule-data-exfil"
  log_analytics_workspace_id = var.log_analytics_id
  display_name               = "NIST IR: Potential Data Exfiltration from Storage"
  description                = "Detects unusually large downloads from Azure Storage (> 1 GB in 10 min)"
  severity                   = "Medium"
  enabled                    = true

  query = <<-QUERY
    StorageBlobLogs
    | where OperationName == "GetBlob"
    | summarize TotalBytes = sum(ResponseBodySize)
        by CallerIpAddress, AccountName, bin(TimeGenerated, 10m)
    | where TotalBytes > 1073741824  // 1 GB
    | project TimeGenerated, CallerIpAddress, AccountName, TotalBytes
  QUERY

  query_frequency = "PT10M"
  query_period    = "PT20M"
  trigger_operator  = "GreaterThan"
  trigger_threshold = 0

  incident_configuration {
    create_incident = true
    grouping {
      enabled                = false
      lookback_duration      = "PT1H"
      reopen_closed_incidents = false
      entity_matching_method  = "AllEntities"
    }
  }

  depends_on = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]
}

###############################################################################
# Logic App — Automated Playbook: Auto-notify on Sentinel Incident
###############################################################################
resource "azurerm_logic_app_workflow" "incident_notify" {
  name                = "nist-playbook-incident-notify"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  identity {
    type = "SystemAssigned"
  }

  # Trigger: Sentinel incident created
  # Action: Send email notification to security team
  workflow_parameters = {
    "$connections" = jsonencode({
      defaultValue = {}
      type         = "Object"
    })
  }
}

# Logic App trigger — HTTP webhook (Sentinel calls this on incident creation)
resource "azurerm_logic_app_trigger_http_request" "sentinel_trigger" {
  name         = "sentinel-incident-trigger"
  logic_app_id = azurerm_logic_app_workflow.incident_notify.id

  schema = jsonencode({
    type = "object"
    properties = {
      incidentId   = { type = "string" }
      severity     = { type = "string" }
      title        = { type = "string" }
      description  = { type = "string" }
      status       = { type = "string" }
    }
  })
}

# Logic App action — Send email notification
resource "azurerm_logic_app_action_http" "notify_security_team" {
  name         = "notify-security-team"
  logic_app_id = azurerm_logic_app_workflow.incident_notify.id
  method       = "POST"

  uri = "https://api.emailprovider.example.com/send"  # Replace with your webhook/email API
  headers = {
    "Content-Type" = "application/json"
  }
  body = jsonencode({
    to      = var.alert_email_receivers[0].email_address
    subject = "🚨 NIST Security Incident: @{triggerBody()?['title']}"
    body    = "Severity: @{triggerBody()?['severity']}\nDescription: @{triggerBody()?['description']}"
  })


}

###############################################################################
# Automation Rule — Link Sentinel Incidents to Logic App Playbook
###############################################################################
resource "azurerm_sentinel_automation_rule" "auto_notify" {
  name                       = "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
  log_analytics_workspace_id = var.log_analytics_id
  display_name               = "NIST: Auto-notify on High/Critical Incidents"
  order                      = 1
  enabled                    = true

  condition {
    property  = "IncidentSeverity"
    operator  = "Contains"
    values    = ["High", "Critical"]
  }

  action_playbook {
    logic_app_id            = azurerm_logic_app_workflow.incident_notify.id
    tenant_id               = data.azurerm_client_config.current.tenant_id
    order                   = 1
  }

  depends_on = [azurerm_sentinel_log_analytics_workspace_onboarding.nist]
}

data "azurerm_client_config" "current" {}
