variable "resource_group_name"      { type = string }
variable "location"                 { type = string }
variable "tags"                     { type = map(string) }
variable "tenant_id"                { type = string }
variable "object_id"                { type = string }
variable "environment"              { type = string }

variable "log_analytics_workspace_id" {
  type    = string
  default = ""
}

variable "subnet_id" {
  type    = string
  default = ""
}
