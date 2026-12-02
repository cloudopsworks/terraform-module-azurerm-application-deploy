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
  description = "Container App on an existing Azure Container Apps environment. Private registry pulls use the provided managed identity."
  type = object({
    resource_group               = string
    container_app_environment_id = string
    identity_id                  = optional(string)
    registry_server              = optional(string)
    cpu                          = optional(number, 0.25)
    memory                       = optional(string, "0.5Gi")
    target_port                  = optional(number)
    external_ingress             = optional(bool, false)
    min_replicas                 = optional(number, 1)
    max_replicas                 = optional(number, 3)
    environment                  = optional(map(string), {})
    tags                         = optional(map(string), {})
  })
}
