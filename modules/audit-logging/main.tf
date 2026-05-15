###############################################################################
# Module: Audit & Logging (NIST AU-2, AU-3, AU-6, AU-9, AU-12)
# Implements: Log Analytics Workspace, Diagnostic Settings,
#             Activity Log → LA, Monitor Alerts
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
# Log Analytics Workspace — Central log store
###############################################################################
resource "azurerm_log_analytics_workspace" "nist" {
  name                = "nist-law-${var.environment}-${random_id.suffix.hex}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  tags                = var.tags
}

resource "random_id" "suffix" {
  byte_length = 4
}

###############################################################################
# Storage Account — Long-term audit log archival
###############################################################################
resource "azurerm_storage_account" "audit_logs" {
  name                     = "nistaudit${random_id.suffix.hex}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "GRS"          # Geo-redundant for compliance
  min_tls_version          = "TLS1_2"
  allow_nested_items_to_be_public = false

  blob_properties {
    delete_retention_policy {
      days = 30
    }
    versioning_enabled = true
  }

  dynamic "network_rules" {
    for_each = var.subnet_id != "" ? [1] : []
    content {
      default_action             = "Deny"
      bypass                     = ["AzureServices", "Logging", "Metrics"]
      virtual_network_subnet_ids = [var.subnet_id]
    }
  }

  tags = var.tags
}

###############################################################################
# Activity Log → Log Analytics (Subscription-level diagnostic setting)
###############################################################################
resource "azurerm_monitor_diagnostic_setting" "activity_log" {
  name               = "nist-activity-log-to-law"
  target_resource_id = "/subscriptions/${var.subscription_id}"

  log_analytics_workspace_id = azurerm_log_analytics_workspace.nist.id
  storage_account_id         = azurerm_storage_account.audit_logs.id

  enabled_log {
    category = "Administrative"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "Security"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "ServiceHealth"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "Alert"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "Recommendation"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "Policy"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "Autoscale"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
  enabled_log {
    category = "ResourceHealth"
    retention_policy {
        enabled = true
        days    = var.log_retention_days
      }
  }
}

###############################################################################
# Action Group — Email alerts for suspicious activity
###############################################################################
resource "azurerm_monitor_action_group" "security_alerts" {
  name                = "nist-security-alerts-${var.environment}"
  resource_group_name = var.resource_group_name
  short_name          = "NISTSec"
  tags                = var.tags

  dynamic "email_receiver" {
    for_each = var.alert_email_receivers
    content {
      name                    = email_receiver.value.name
      email_address           = email_receiver.value.email_address
      use_common_alert_schema = true
    }
  }
}

###############################################################################
# Activity Log Alerts — Suspicious / High-Risk Events
###############################################################################

# Alert on write/delete operations to Key Vault
resource "azurerm_monitor_activity_log_alert" "key_vault_operations" {
  name                = "nist-alert-keyvault-ops"
  resource_group_name = var.resource_group_name
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Alert on Key Vault write or delete operations"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    resource_type  = "Microsoft.KeyVault/vaults"
    operation_name = "Microsoft.KeyVault/vaults/write"
    level          = "Warning"
    status         = "Succeeded"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security_alerts.id
  }
}

# Alert on policy assignment changes
resource "azurerm_monitor_activity_log_alert" "policy_changes" {
  name                = "nist-alert-policy-changes"
  resource_group_name = var.resource_group_name
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Alert when Azure Policy assignments are modified"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Authorization/policyAssignments/write"
    level          = "Warning"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security_alerts.id
  }
}

# Alert on Role Assignment changes (privilege escalation detection)
resource "azurerm_monitor_activity_log_alert" "rbac_changes" {
  name                = "nist-alert-rbac-changes"
  resource_group_name = var.resource_group_name
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Alert on RBAC role assignment changes — potential privilege escalation"
  tags                = var.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Authorization/roleAssignments/write"
    level          = "Warning"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security_alerts.id
  }
}

# Alert on Security Center findings
resource "azurerm_monitor_activity_log_alert" "security_center" {
  name                = "nist-alert-defender-findings"
  resource_group_name = var.resource_group_name
  scopes              = ["/subscriptions/${var.subscription_id}"]
  description         = "Alert on Defender for Cloud high-severity security alerts"
  tags                = var.tags

  criteria {
    category = "Security"
    level    = "Error"
  }

  action {
    action_group_id = azurerm_monitor_action_group.security_alerts.id
  }
}

###############################################################################
# Defender for Cloud — Security Contact
###############################################################################
resource "azurerm_security_center_contact" "nist" {
  email               = var.security_contact_email
  phone               = "+1-555-000-0000"
  alert_notifications = true
  alerts_to_admins    = true
}
