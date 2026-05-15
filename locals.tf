###############################################################################
# Locals
###############################################################################
locals {
  common_tags = {
    Environment        = var.environment
    ManagedBy          = "Terraform"
    ComplianceFramework = "NIST-800-53"
    Owner              = "SecurityTeam"
  }
}
