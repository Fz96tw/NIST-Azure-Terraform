output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.nist.id
}

output "log_analytics_workspace_name" {
  value = azurerm_log_analytics_workspace.nist.name
}

output "audit_storage_account_id" {
  value = azurerm_storage_account.audit_logs.id
}

output "action_group_id" {
  value = azurerm_monitor_action_group.security_alerts.id
}
