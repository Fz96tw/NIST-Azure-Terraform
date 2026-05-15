###############################################################################
# Module: Encryption (NIST SC-8, SC-12, SC-13, SC-28)
# Implements: Key Vault (HSM-backed), Disk Encryption Set (CMK),
#             TLS-minimum policy, Storage encryption
###############################################################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
  }
}

data "azurerm_client_config" "current" {}

###############################################################################
# Azure Key Vault — Centralised Key Management
###############################################################################
resource "azurerm_key_vault" "nist" {
  name                        = "nist-kv-${var.environment}-${random_id.kv.hex}"
  location                    = var.location
  resource_group_name         = var.resource_group_name
  tenant_id                   = var.tenant_id
  sku_name                    = "premium"          # Premium = HSM-backed keys
  soft_delete_retention_days  = 90
  purge_protection_enabled    = true               # Required for CMK/NIST
  enable_rbac_authorization   = true               # RBAC instead of access policies
  tags                        = var.tags

  network_acls {
    default_action             = "Deny"
    bypass                     = "AzureServices"
    virtual_network_subnet_ids = var.subnet_id != "" ? [var.subnet_id] : []
  }
}

resource "random_id" "kv" {
  byte_length = 4
}

# Terraform deployer gets Key Vault Administrator (needed to create keys)
resource "azurerm_role_assignment" "kv_admin" {
  scope                = azurerm_key_vault.nist.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = var.object_id
}

###############################################################################
# Key Vault Keys — CMK for Disk Encryption and Storage
###############################################################################
resource "azurerm_key_vault_key" "disk_encryption" {
  name         = "nist-disk-cmk"
  key_vault_id = azurerm_key_vault.nist.id
  key_type     = "RSA-HSM"          # HSM-protected
  key_size     = 4096
  key_opts     = ["decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey"]

  rotation_policy {
    automatic {
      time_before_expiry = "P30D"   # Auto-rotate 30 days before expiry
    }
    expire_after         = "P365D"  # Rotate annually
    notify_before_expiry = "P30D"
  }

  depends_on = [azurerm_role_assignment.kv_admin]
}

resource "azurerm_key_vault_key" "storage_encryption" {
  name         = "nist-storage-cmk"
  key_vault_id = azurerm_key_vault.nist.id
  key_type     = "RSA-HSM"
  key_size     = 4096
  key_opts     = ["decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey"]

  rotation_policy {
    automatic {
      time_before_expiry = "P30D"
    }
    expire_after         = "P365D"
    notify_before_expiry = "P30D"
  }

  depends_on = [azurerm_role_assignment.kv_admin]
}

###############################################################################
# User-Assigned Managed Identity — for Disk Encryption Set
###############################################################################
resource "azurerm_user_assigned_identity" "disk_encryption" {
  name                = "nist-disk-enc-identity-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_role_assignment" "disk_enc_kv" {
  scope                = azurerm_key_vault.nist.id
  role_definition_name = "Key Vault Crypto Service Encryption User"
  principal_id         = azurerm_user_assigned_identity.disk_encryption.principal_id
}

###############################################################################
# Disk Encryption Set — CMK for managed disks
###############################################################################
resource "azurerm_disk_encryption_set" "nist" {
  name                = "nist-disk-enc-set-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  key_vault_key_id    = azurerm_key_vault_key.disk_encryption.id
  tags                = var.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.disk_encryption.id]
  }

  depends_on = [azurerm_role_assignment.disk_enc_kv]
}

###############################################################################
# Example NIST-compliant Storage Account (with CMK + TLS 1.2+)
###############################################################################
resource "azurerm_storage_account" "nist_secure" {
  name                     = "nistsec${random_id.kv.hex}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "GRS"
  min_tls_version          = "TLS1_2"              # Enforce TLS 1.2+
  https_traffic_only_enabled = true                # No plain HTTP
  allow_nested_items_to_be_public   = false
  infrastructure_encryption_enabled = true

  dynamic "network_rules" {
    for_each = var.subnet_id != "" ? [1] : []
    content {
      default_action             = "Deny"
      bypass                     = ["AzureServices"]
      virtual_network_subnet_ids = [var.subnet_id]
    }
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.disk_encryption.id]
  }

  customer_managed_key {
    key_vault_key_id          = azurerm_key_vault_key.storage_encryption.id
    user_assigned_identity_id = azurerm_user_assigned_identity.disk_encryption.id
  }

  tags = var.tags

  depends_on = [azurerm_role_assignment.disk_enc_kv]
}

###############################################################################
# Key Vault Diagnostic Settings → Log Analytics (forward KV audit logs)
###############################################################################
resource "azurerm_monitor_diagnostic_setting" "key_vault_logs" {
  name               = "nist-kv-diag"
  target_resource_id = azurerm_key_vault.nist.id

  # Log Analytics workspace ID — passed in from parent
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AuditEvent"
    retention_policy {
      enabled = true
      days    = 90
    }
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
