###############################################################################
# Root Variables
###############################################################################

variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Azure Tenant (Directory) ID"
  type        = string
}

variable "object_id" {
  description = "Object ID of the principal deploying Terraform (for Key Vault access)"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the root resource group for NIST resources"
  type        = string
  default     = "nist-compliance-rg"
}

variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Deployment environment (prod, staging, dev)"
  type        = string
  default     = "prod"
  validation {
    condition     = contains(["prod", "staging", "dev"], var.environment)
    error_message = "Environment must be one of: prod, staging, dev."
  }
}

variable "log_retention_days" {
  description = "Number of days to retain logs in Log Analytics"
  type        = number
  default     = 90
  validation {
    condition     = var.log_retention_days >= 30
    error_message = "NIST requires at least 30 days log retention."
  }
}

variable "alert_email_receivers" {
  description = "List of email addresses for security alerts"
  type = list(object({
    name          = string
    email_address = string
  }))
}

variable "security_contact_email" {
  description = "Primary security contact email for Defender for Cloud"
  type        = string
}

variable "admin_group_members" {
  description = "List of AAD user/service principal object IDs for the admin group"
  type        = list(string)
  default     = []
}

variable "readonly_group_members" {
  description = "List of AAD user/service principal object IDs for the read-only group"
  type        = list(string)
  default     = []
}
