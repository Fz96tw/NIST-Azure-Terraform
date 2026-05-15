# Module: networking

Implements NIST SP 800-53 controls **SC-7, AC-4** — boundary protection and information flow enforcement.

## Resources

### `azurerm_virtual_network.nist`
Creates the core **Azure Virtual Network (VNet)** for the NIST-compliant environment. The VNet provides network isolation — all resources deployed within it are logically separated from other networks by default. The address space is configurable via `var.vnet_cidr` to fit within an existing IP plan (SC-7).

### `azurerm_subnet.nist_services`
Creates a dedicated subnet within the VNet for NIST-controlled services (Key Vault, Storage, etc.). Two critical **Service Endpoints** are enabled on this subnet:

- `Microsoft.KeyVault` — allows Key Vault network ACLs to accept traffic from this subnet while denying all other sources, ensuring only workloads on this subnet can access encryption keys (SC-7, AC-4).
- `Microsoft.Storage` — allows Storage Account network rules to permit traffic from this subnet, enabling the storage firewall to block all public internet access while still allowing authorized workloads to read and write data (SC-7, AC-4).

Together, these two resources form the network boundary that downstream modules (encryption, audit-logging) reference to enforce private-only access to sensitive Azure PaaS services.
