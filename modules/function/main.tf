##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

locals {
  runtime_count = length(compact([
    var.settings.runtime.node_version,
    var.settings.runtime.python_version,
    var.settings.runtime.dotnet_version,
    var.settings.runtime.java_version,
    var.settings.runtime.powershell_core_version,
    var.settings.runtime.use_custom_runtime ? "custom" : null,
  ]))

  package_sha = var.artifact.destroy ? null : try(filesha256(var.artifact.package_path), null)
  package_md5 = var.artifact.destroy ? null : try(filemd5(var.artifact.package_path), null)

  package_environment = local.package_sha == null ? {} : {
    WEBSITE_RUN_FROM_PACKAGE                     = azurerm_storage_blob.package[0].url
    WEBSITE_RUN_FROM_PACKAGE_BLOB_MI_RESOURCE_ID = var.settings.identity_id
  }
}

resource "azurerm_storage_blob" "package" {
  count = local.package_sha == null ? 0 : 1

  name                   = "${var.release_name}/${local.package_sha}.zip"
  storage_account_name   = var.settings.package_storage_account_name
  storage_container_name = var.settings.package_storage_container_name
  type                   = "Block"
  source                 = var.artifact.package_path
  content_type           = "application/zip"
  content_md5            = local.package_md5

  lifecycle {
    create_before_destroy = true
  }
}

resource "azurerm_linux_function_app" "this" {
  name                                           = var.release_name
  resource_group_name                            = var.settings.resource_group
  location                                       = var.settings.location
  service_plan_id                                = var.settings.service_plan_id
  storage_account_name                           = var.settings.storage_account_name
  storage_uses_managed_identity                  = true
  https_only                                     = true
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false
  key_vault_reference_identity_id                = var.settings.identity_id
  app_settings = merge(var.settings.app_settings, local.package_environment, {
    AzureWebJobsStorage__credential = "managedidentity"
    AzureWebJobsStorage__clientId   = var.settings.storage_identity_client_id
  })
  tags = var.settings.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [var.settings.identity_id]
  }

  site_config {
    ftps_state = "Disabled"
    application_stack {
      node_version                = var.settings.runtime.node_version
      python_version              = var.settings.runtime.python_version
      dotnet_version              = var.settings.runtime.dotnet_version
      use_dotnet_isolated_runtime = var.settings.runtime.dotnet_isolated
      java_version                = var.settings.runtime.java_version
      powershell_core_version     = var.settings.runtime.powershell_core_version
      use_custom_runtime          = var.settings.runtime.use_custom_runtime ? true : null
    }
  }

  lifecycle {
    precondition {
      condition     = !var.artifact.destroy
      error_message = "artifact.destroy is only valid for a Terraform destroy plan, not for normal changes."
    }
    precondition {
      condition = (
        local.package_sha != null && endswith(lower(coalesce(var.artifact.package_path, "-")), ".zip") &&
        var.artifact.image == null && local.runtime_count == 1 &&
        (var.settings.runtime.dotnet_isolated == null || var.settings.runtime.dotnet_version != null)
      )
      error_message = "Supply a readable Functions .zip with host.json at its root and select exactly one runtime. Only .NET accepts dotnet_isolated."
    }
    precondition {
      condition = !anytrue([for name in keys(var.settings.app_settings) :
        startswith(upper(name), "AZUREWEBJOBSSTORAGE") ||
        contains(["WEBSITE_RUN_FROM_PACKAGE", "WEBSITE_RUN_FROM_PACKAGE_BLOB_MI_RESOURCE_ID", "SCM_DO_BUILD_DURING_DEPLOYMENT", "FUNCTIONS_WORKER_RUNTIME", "FUNCTIONS_EXTENSION_VERSION"], upper(name))
      ])
      error_message = "App settings may not override module-owned runtime, host storage, or deployment-package configuration."
    }
  }
}
