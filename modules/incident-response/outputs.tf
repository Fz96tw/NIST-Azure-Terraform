output "sentinel_workspace_id" {
  value = var.log_analytics_id
}

output "logic_app_id" {
  value = azurerm_logic_app_workflow.incident_notify.id
}
