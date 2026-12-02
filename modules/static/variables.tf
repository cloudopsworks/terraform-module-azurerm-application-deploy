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
  description = "Dedicated, existing public static-website storage account. No shared $web account."
  type = object({
    storage_account_name = string
    storage_account_id   = string
    index_document       = optional(string, "index.html")
    error_404_document   = optional(string)
    cache_control        = optional(string, "max-age=300")
  })
  validation {
    condition     = endswith(lower(var.settings.storage_account_id), "/storageaccounts/${lower(var.settings.storage_account_name)}")
    error_message = "storage_account_id and storage_account_name must identify the same account."
  }
}
