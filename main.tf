###############################################################################
# NIST 800-53 Compliance on Azure — Root Module
# Orchestrates: Access Control, Audit & Logging, Encryption,
#               Configuration Management, Vulnerability Mgmt, Incident Response
###############################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.47"
    }
  }

  # Uncomment for remote state in Azure Storage
  # backend "azurerm" {
  #   resource_group_name  = "tfstate-rg"
  #   storage_account_name = "tfstateaccount"
  #   container_name       = "tfstate"
  #   key                  = "nist-compliance.terraform.tfstate"
  # }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}

provider "azuread" {}

###############################################################################
# Core Resource Group
###############################################################################
resource "azurerm_resource_group" "nist" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

###############################################################################
# Module: Networking (SC-7) — VNet, NIST services subnet
###############################################################################
module "networking" {
  source = "./modules/networking"

  resource_group_name = azurerm_resource_group.nist.name
  location            = var.location
  tags                = local.common_tags
  environment         = var.environment
}

###############################################################################
# Module: Access Control (AC) — AAD, MFA, RBAC, Least Privilege
###############################################################################
module "access_control" {
  source = "./modules/access-control"

  resource_group_name = azurerm_resource_group.nist.name
  location            = var.location
  tags                = local.common_tags

  admin_group_members    = var.admin_group_members
  readonly_group_members = var.readonly_group_members
  subscription_id        = var.subscription_id
  environment            = var.environment
}

###############################################################################
# Module: Audit & Logging (AU) — Activity Logs, Log Analytics, Alerts
###############################################################################
module "audit_logging" {
  source = "./modules/audit-logging"

  resource_group_name = azurerm_resource_group.nist.name
  location            = var.location
  tags                = local.common_tags

  log_retention_days         = var.log_retention_days
  alert_email_receivers      = var.alert_email_receivers
  security_contact_email     = var.security_contact_email
  subscription_id            = var.subscription_id
  environment                = var.environment
  subnet_id                  = module.networking.subnet_id
}

###############################################################################
# Module: Encryption (SC) — Disk Encryption, TLS, Key Vault
###############################################################################
module "encryption" {
  source = "./modules/encryption"

  resource_group_name = azurerm_resource_group.nist.name
  location            = var.location
  tags                = local.common_tags

  tenant_id                  = var.tenant_id
  object_id                  = var.object_id
  environment                = var.environment
  log_analytics_workspace_id = module.audit_logging.log_analytics_workspace_id
  subnet_id                  = module.networking.subnet_id
}

###############################################################################
# Module: Configuration Management (CM) — Azure Policy, Defender Compliance
###############################################################################
module "configuration_management" {
  source = "./modules/configuration-management"

  resource_group_name = azurerm_resource_group.nist.name
  location            = var.location
  tags                = local.common_tags

  subscription_id = var.subscription_id
  environment     = var.environment
}

###############################################################################
# Module: Vulnerability Management (RA) — Defender for Cloud Plans
###############################################################################
module "vulnerability_management" {
  source = "./modules/vulnerability-management"

  resource_group_name    = azurerm_resource_group.nist.name
  location               = var.location
  tags                   = local.common_tags
  log_analytics_id       = module.audit_logging.log_analytics_workspace_id
  log_analytics_name     = module.audit_logging.log_analytics_workspace_name
  security_contact_email = var.security_contact_email
  subscription_id        = var.subscription_id

  depends_on = [module.audit_logging]
}

###############################################################################
# Module: Incident Response (IR) — Sentinel, Logic App Playbooks, Alerts
###############################################################################
module "incident_response" {
  source = "./modules/incident-response"

  resource_group_name      = azurerm_resource_group.nist.name
  location                 = var.location
  tags                     = local.common_tags
  log_analytics_id         = module.audit_logging.log_analytics_workspace_id
  log_analytics_name       = module.audit_logging.log_analytics_workspace_name
  alert_email_receivers    = var.alert_email_receivers

  depends_on = [module.audit_logging]
}
