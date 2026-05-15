variable "resource_group_name"    { type = string }
variable "location"               { type = string }
variable "tags"                   { type = map(string) }
variable "subscription_id"        { type = string }
variable "environment"            { type = string }
variable "subnet_id" {
  type    = string
  default = ""
}
variable "log_retention_days" {
  type    = number
  default = 90
}
variable "security_contact_email" { type = string }

variable "alert_email_receivers" {
  type = list(object({
    name          = string
    email_address = string
  }))
}
