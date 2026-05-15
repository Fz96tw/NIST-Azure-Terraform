###############################################################################
# Module: Configuration Management (NIST CM-2, CM-6, CM-7, CM-8)
# Implements: Azure Policy assignments mapped to NIST 800-53 controls,
#             Defender for Cloud NIST compliance dashboard enablement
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
# Built-in Azure Policy Initiative: NIST SP 800-53 Rev 5
# This single assignment activates 900+ controls in Defender for Cloud
###############################################################################
resource "azurerm_subscription_policy_assignment" "nist_800_53" {
  name                 = "nist-sp-800-53-rev5"
  display_name         = "NIST SP 800-53 Rev. 5"
  policy_definition_id = "/providers/Microsoft.Authorization/policySetDefinitions/179d1daa-458f-4e47-8086-2a68d0d6c38f"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  description          = "NIST 800-53 Rev5 compliance initiative — Defender for Cloud dashboard"

  identity {
    type = "SystemAssigned"
  }

  location = var.location
}

###############################################################################
# Individual Enforce Policies (deny/audit non-compliant resources)
###############################################################################

# 1. Require TLS 1.2+ on Storage Accounts
resource "azurerm_subscription_policy_assignment" "storage_tls" {
  name                 = "nist-storage-min-tls"
  display_name         = "NIST: Storage accounts should use TLS 1.2+"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/fe83a0eb-a853-422d-aac2-1bffd182c5d0"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "Deny" }
  })
}

# 2. Deny public blob access on Storage Accounts
resource "azurerm_subscription_policy_assignment" "no_public_blob" {
  name                 = "nist-no-public-blob"
  display_name         = "NIST: Deny public blob access on storage accounts"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/4fa4b6c0-31ca-4c0d-b10d-24b96f62a751"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "Deny" }
  })
}

# 3. Require Disk Encryption on VMs
resource "azurerm_subscription_policy_assignment" "vm_disk_encryption" {
  name                 = "nist-vm-disk-encryption"
  display_name         = "NIST: Virtual machines should encrypt temp disks, caches, and data flows"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/0961003e-5a0a-4549-abde-af6a37f2724d"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "AuditIfNotExists" }
  })
}

# 4. Require HTTPS on App Services / Web Apps
resource "azurerm_subscription_policy_assignment" "https_only" {
  name                 = "nist-https-only"
  display_name         = "NIST: Web Application should only be accessible over HTTPS"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/a4af4a39-4135-47fb-b175-47fbdf85311d"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "Deny" }
  })
}

# 5. Require SQL Server Auditing
resource "azurerm_subscription_policy_assignment" "sql_auditing" {
  name                 = "nist-sql-auditing"
  display_name         = "NIST: Auditing on SQL server should be enabled"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/a6fb4358-5bf4-4ad7-ba82-2cd2f41ce5e9"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "AuditIfNotExists" }
  })
}

# 6. Require Azure Key Vault to have purge protection
resource "azurerm_subscription_policy_assignment" "kv_purge_protection" {
  name                 = "nist-kv-purge-protection"
  display_name         = "NIST: Key vaults should have deletion protection enabled"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/0b60c0b2-2dc2-4e1c-b5c9-abbed971de53"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "Deny" }
  })
}

# 7. MFA should be enabled for subscription owners
resource "azurerm_subscription_policy_assignment" "mfa_owners" {
  name                 = "nist-mfa-owners"
  display_name         = "NIST: MFA should be enabled on accounts with owner permissions"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/aa633080-8b72-40c4-a2d7-d00c03e80bed"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "AuditIfNotExists" }
  })
}

# 8. Deny RDP from internet (network hardening)
resource "azurerm_subscription_policy_assignment" "no_rdp_internet" {
  name                 = "nist-no-rdp-internet"
  display_name         = "NIST: RDP access from the Internet should be blocked"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/e372f825-a257-4fb8-9175-797a8a8627d4"
  subscription_id      = "/subscriptions/${var.subscription_id}"

  parameters = jsonencode({
    effect = { value = "Deny" }
  })
}

###############################################################################
# Defender for Cloud — Auto-provisioning + NIST compliance standard
###############################################################################
resource "azurerm_security_center_auto_provisioning" "mma" {
  auto_provision = "On"
}

resource "azurerm_security_center_subscription_pricing" "defender_server" {
  tier          = "Standard"
  resource_type = "VirtualMachines"
}

resource "azurerm_security_center_subscription_pricing" "defender_storage" {
  tier          = "Standard"
  resource_type = "StorageAccounts"
}

resource "azurerm_security_center_subscription_pricing" "defender_sql" {
  tier          = "Standard"
  resource_type = "SqlServers"
}

resource "azurerm_security_center_subscription_pricing" "defender_keyvault" {
  tier          = "Standard"
  resource_type = "KeyVaults"
}

resource "azurerm_security_center_subscription_pricing" "defender_arm" {
  tier          = "Standard"
  resource_type = "Arm"
}
