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
  description = "Linux Azure Function on a supported pre-provisioned service plan, with user-assigned storage access."
  type = object({
    resource_group                 = string
    location                       = string
    service_plan_id                = string
    identity_id                    = string
    storage_account_name           = string
    storage_identity_client_id     = string
    package_storage_account_name   = string
    package_storage_container_name = string
    runtime = object({
      node_version            = optional(string)
      python_version          = optional(string)
      dotnet_version          = optional(string)
      dotnet_isolated         = optional(bool)
      java_version            = optional(string)
      powershell_core_version = optional(string)
      use_custom_runtime      = optional(bool, false)
    })
    app_settings = optional(map(string), {})
    tags         = optional(map(string), {})
  })
}
