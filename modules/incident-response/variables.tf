variable "resource_group_name"   { type = string }
variable "location"              { type = string }
variable "tags"                  { type = map(string) }
variable "log_analytics_id"      { type = string }
variable "log_analytics_name"    { type = string }

variable "alert_email_receivers" {
  type = list(object({
    name          = string
    email_address = string
  }))
}
