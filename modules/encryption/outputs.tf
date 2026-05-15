output "key_vault_id" {
  value = azurerm_key_vault.nist.id
}

output "key_vault_uri" {
  value = azurerm_key_vault.nist.vault_uri
}

output "disk_encryption_set_id" {
  value = azurerm_disk_encryption_set.nist.id
}
