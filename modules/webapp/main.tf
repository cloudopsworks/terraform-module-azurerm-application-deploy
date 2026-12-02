##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

locals {
  image_selected  = var.artifact.image != null
  image_reference = try(regex("^([^/]+)/(.+@sha256:[a-f0-9]{64})$", var.artifact.image), [])
  runtime_count   = length(compact(values(var.settings.runtime)))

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

resource "azurerm_linux_web_app" "this" {
  name                                           = var.release_name
  resource_group_name                            = var.settings.resource_group
  location                                       = var.settings.location
  service_plan_id                                = var.settings.service_plan_id
  https_only                                     = true
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false
  app_settings                                   = merge(var.settings.app_settings, local.package_environment)
  key_vault_reference_identity_id                = var.settings.identity_id
  tags                                           = var.settings.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [var.settings.identity_id]
  }

  site_config {
    ftps_state                                    = "Disabled"
    app_command_line                              = var.settings.startup_command
    container_registry_use_managed_identity       = local.image_selected && var.settings.registry_identity_client_id != null
    container_registry_managed_identity_client_id = local.image_selected ? var.settings.registry_identity_client_id : null

    application_stack {
      docker_image_name   = try(local.image_reference[1], null)
      docker_registry_url = try("https://${local.image_reference[0]}", null)
      node_version        = local.image_selected ? null : var.settings.runtime.node_version
      python_version      = local.image_selected ? null : var.settings.runtime.python_version
      dotnet_version      = local.image_selected ? null : var.settings.runtime.dotnet_version
      php_version         = local.image_selected ? null : var.settings.runtime.php_version
    }
  }

  lifecycle {
    precondition {
      condition     = !var.artifact.destroy
      error_message = "artifact.destroy is only valid for a Terraform destroy plan, not for normal changes."
    }
    precondition {
      condition = local.image_selected ? length(local.image_reference) == 2 && var.artifact.package_path == null && local.runtime_count == 0 : (
        local.package_sha != null && endswith(lower(coalesce(var.artifact.package_path, "-")), ".zip") &&
        var.settings.package_storage_account_name != null && var.settings.package_storage_container_name != null &&
        local.runtime_count == 1
      )
      error_message = "Supply exactly one digest-pinned image (no runtime settings), or a readable .zip, private package storage, and exactly one built-in runtime."
    }
    precondition {
      condition = length(setintersection(toset([for name in keys(var.settings.app_settings) : upper(name)]), toset([
        "WEBSITE_RUN_FROM_PACKAGE", "WEBSITE_RUN_FROM_PACKAGE_BLOB_MI_RESOURCE_ID", "SCM_DO_BUILD_DURING_DEPLOYMENT",
        "DOCKER_REGISTRY_SERVER_URL", "DOCKER_REGISTRY_SERVER_USERNAME", "DOCKER_REGISTRY_SERVER_PASSWORD",
      ]))) == 0
      error_message = "App settings may not override deployment-package, builder, or registry settings owned by this module."
    }
  }
}
