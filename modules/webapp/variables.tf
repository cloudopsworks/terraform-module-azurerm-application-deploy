##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

variable "release_name" {
  description = "Stable release name scoped to this Terraform state."
  type        = string
  validation {
    condition     = length(trimspace(var.release_name)) > 0
    error_message = "release_name must not be empty."
  }
}

variable "artifact" {
  description = "Prepared deployment inputs. Paths are absolute, and image references use a sha256 digest. Set destroy only for a destroy plan."
  type = object({
    image        = optional(string)
    package_path = optional(string)
    static_dir   = optional(string)
    openapi_path = optional(string)
    version      = optional(string)
    destroy      = optional(bool, false)
  })
  default = {}
}

variable "settings" {
  description = "Linux App Service on a pre-provisioned plan with a pre-provisioned user-assigned identity."
  type = object({
    resource_group                 = string
    location                       = string
    service_plan_id                = string
    identity_id                    = string
    registry_identity_client_id    = optional(string)
    package_storage_account_name   = optional(string)
    package_storage_container_name = optional(string)
    runtime = optional(object({
      node_version   = optional(string)
      python_version = optional(string)
      dotnet_version = optional(string)
      php_version    = optional(string)
    }), {})
    startup_command = optional(string)
    app_settings    = optional(map(string), {})
    tags            = optional(map(string), {})
  })
}
