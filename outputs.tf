###############################################################################
# Root Outputs
###############################################################################

output "resource_group_name" {
  description = "Name of the NIST compliance resource group"
  value       = azurerm_resource_group.nist.name
}

output "log_analytics_workspace_id" {
  description = "Log Analytics Workspace resource ID"
  value       = module.audit_logging.log_analytics_workspace_id
}

output "key_vault_uri" {
  description = "URI of the Key Vault for encryption key management"
  value       = module.encryption.key_vault_uri
}

output "sentinel_workspace_id" {
  description = "Microsoft Sentinel Log Analytics Workspace ID"
  value       = module.incident_response.sentinel_workspace_id
}

output "defender_contact_email" {
  description = "Security contact email registered with Defender for Cloud"
  value       = var.security_contact_email
}
