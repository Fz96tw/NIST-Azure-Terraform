###############################################################################
# Module: Access Control (NIST AC-2, AC-3, AC-5, AC-6, IA-2, IA-5)
# Implements: Azure AD Groups, RBAC, Least Privilege, Conditional Access Policy
###############################################################################

terraform {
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
}

###############################################################################
# Azure AD — Security Groups
###############################################################################

# Admin group — assigned Contributor at subscription scope
resource "azuread_group" "nist_admins" {
  display_name     = "NIST-Admins-${var.environment}"
  security_enabled = true
  description      = "NIST admins with elevated Azure RBAC rights"
  members          = var.admin_group_members
}

# Read-only group — assigned Reader at subscription scope
resource "azuread_group" "nist_readonly" {
  display_name     = "NIST-ReadOnly-${var.environment}"
  security_enabled = true
  description      = "NIST read-only users — least privilege"
  members          = var.readonly_group_members
}

###############################################################################
# RBAC — Role Assignments (Least Privilege)
###############################################################################

# Admins → Contributor (NOT Owner — least privilege)
resource "azurerm_role_assignment" "admin_contributor" {
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Contributor"
  principal_id         = azuread_group.nist_admins.object_id
}

# Read-only users → Reader
resource "azurerm_role_assignment" "readonly_reader" {
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Reader"
  principal_id         = azuread_group.nist_readonly.object_id
}

# Security Admins → Security Admin role (Defender for Cloud)
resource "azurerm_role_assignment" "admin_security" {
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Security Admin"
  principal_id         = azuread_group.nist_admins.object_id
}

###############################################################################
# Conditional Access — Require MFA for All Users
# NOTE: Requires Azure AD Premium P1/P2. Uses azuread provider.
###############################################################################

resource "azuread_conditional_access_policy" "require_mfa" {
  display_name = "NIST-RequireMFA-AllUsers-${var.environment}"
  state        = "enabled"

  conditions {
    client_app_types = ["all"]

    applications {
      included_applications = ["All"]
    }

    users {
      included_users = ["All"]
      excluded_users = [] # Add break-glass account object IDs here
    }

    locations {
      included_locations = ["All"]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["mfa"]
  }
}

# Block Legacy Authentication (common attack vector)
resource "azuread_conditional_access_policy" "block_legacy_auth" {
  display_name = "NIST-BlockLegacyAuth-${var.environment}"
  state        = "enabled"

  conditions {
    client_app_types = [
      "exchangeActiveSync",
      "other"
    ]

    applications {
      included_applications = ["All"]
    }

    users {
      included_users = ["All"]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["block"]
  }
}

# Require compliant/hybrid-joined device for admins
resource "azuread_conditional_access_policy" "require_compliant_device_admins" {
  display_name = "NIST-RequireCompliantDevice-Admins-${var.environment}"
  state        = "enabled"

  conditions {
    client_app_types = ["all"]

    applications {
      included_applications = ["All"]
    }

    users {
      included_groups = [azuread_group.nist_admins.object_id]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["compliantDevice", "domainJoinedDevice"]
  }
}
