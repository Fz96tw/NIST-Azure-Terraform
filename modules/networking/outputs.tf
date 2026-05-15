output "vnet_id" {
  value = azurerm_virtual_network.nist.id
}

output "subnet_id" {
  value = azurerm_subnet.nist_services.id
}
