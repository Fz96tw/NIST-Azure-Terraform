output "admin_group_object_id" {
  value = azuread_group.nist_admins.object_id
}

output "readonly_group_object_id" {
  value = azuread_group.nist_readonly.object_id
}
