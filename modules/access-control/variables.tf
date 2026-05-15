variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "tags"                { type = map(string) }
variable "subscription_id"     { type = string }
variable "environment"         { type = string }

variable "admin_group_members" {
  type    = list(string)
  default = []
}

variable "readonly_group_members" {
  type    = list(string)
  default = []
}
