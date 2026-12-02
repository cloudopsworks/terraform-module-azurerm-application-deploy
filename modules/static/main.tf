##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

locals {
  files = var.artifact.destroy ? toset([]) : try(fileset(var.artifact.static_dir, "**"), toset([]))
  content_types = {
    css   = "text/css"
    gif   = "image/gif"
    html  = "text/html"
    ico   = "image/x-icon"
    jpeg  = "image/jpeg"
    jpg   = "image/jpeg"
    js    = "text/javascript"
    json  = "application/json"
    mjs   = "text/javascript"
    png   = "image/png"
    svg   = "image/svg+xml"
    txt   = "text/plain"
    wasm  = "application/wasm"
    webp  = "image/webp"
    woff  = "font/woff"
    woff2 = "font/woff2"
    xml   = "application/xml"
  }
}

resource "azurerm_storage_account_static_website" "this" {
  storage_account_id = var.settings.storage_account_id
  index_document     = var.settings.index_document
  error_404_document = var.settings.error_404_document

  lifecycle {
    precondition {
      condition     = !var.artifact.destroy
      error_message = "artifact.destroy is only valid for a Terraform destroy plan, not for normal changes."
    }
    precondition {
      condition     = contains(local.files, var.settings.index_document) && (var.settings.error_404_document == null ? true : contains(local.files, var.settings.error_404_document))
      error_message = "The prepared static asset directory must contain the configured index and error documents."
    }
  }
}

resource "azurerm_storage_blob" "asset" {
  for_each = local.files

  name                   = each.key
  storage_account_name   = var.settings.storage_account_name
  storage_container_name = "$web"
  type                   = "Block"
  source                 = "${var.artifact.static_dir}/${each.key}"
  content_md5            = filemd5("${var.artifact.static_dir}/${each.key}")
  content_type           = lookup(local.content_types, lower(element(reverse(split(".", each.key)), 0)), "application/octet-stream")
  cache_control          = var.settings.cache_control

  depends_on = [azurerm_storage_account_static_website.this]
}
