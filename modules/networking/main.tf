###############################################################################
# Module: Networking (NIST SC-7, AC-4)
# Implements: VNet, NIST services subnet with service endpoints for
#             Key Vault and Storage — used to lock down network access
###############################################################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
  }
}

resource "azurerm_virtual_network" "nist" {
  name                = "nist-vnet-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.vnet_cidr]
  tags                = var.tags
}

resource "azurerm_subnet" "nist_services" {
  name                 = "nist-services-subnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.nist.name
  address_prefixes     = [var.subnet_cidr]

  service_endpoints = [
    "Microsoft.KeyVault",
    "Microsoft.Storage",
  ]
}
