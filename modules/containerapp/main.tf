##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

resource "azurerm_container_app" "this" {
  name                         = var.release_name
  resource_group_name          = var.settings.resource_group
  container_app_environment_id = var.settings.container_app_environment_id
  revision_mode                = "Single"
  tags                         = var.settings.tags

  dynamic "identity" {
    for_each = var.settings.identity_id == null ? [] : [var.settings.identity_id]
    content {
      type         = "UserAssigned"
      identity_ids = [identity.value]
    }
  }

  dynamic "registry" {
    for_each = var.settings.registry_server == null ? [] : [var.settings.registry_server]
    content {
      server   = registry.value
      identity = var.settings.identity_id
    }
  }

  dynamic "ingress" {
    for_each = var.settings.target_port == null ? [] : [var.settings.target_port]
    content {
      target_port      = ingress.value
      external_enabled = var.settings.external_ingress
      transport        = "auto"
      traffic_weight {
        latest_revision = true
        percentage      = 100
      }
    }
  }

  template {
    min_replicas = var.settings.min_replicas
    max_replicas = var.settings.max_replicas
    container {
      name   = "app"
      image  = coalesce(var.artifact.image, "invalid")
      cpu    = var.settings.cpu
      memory = var.settings.memory
      dynamic "env" {
        for_each = var.settings.environment
        content {
          name  = env.key
          value = env.value
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = !var.artifact.destroy
      error_message = "artifact.destroy is only valid for a Terraform destroy plan, not for normal changes."
    }
    precondition {
      condition     = can(regex("^[^/]+/.+@sha256:[a-f0-9]{64}$", var.artifact.image))
      error_message = "A fully qualified digest-pinned container image is required."
    }
    precondition {
      condition = var.settings.registry_server == null ? true : (
        var.settings.identity_id != null &&
        startswith(coalesce(var.artifact.image, "-"), "${var.settings.registry_server}/")
      )
      error_message = "A configured private registry requires a user-assigned identity and must match the image host."
    }
    precondition {
      condition = (
        var.settings.min_replicas >= 0 && var.settings.max_replicas >= max(1, var.settings.min_replicas) &&
        (!var.settings.external_ingress || var.settings.target_port != null)
      )
      error_message = "Replicas must form a valid range and external ingress requires target_port."
    }
  }
}
