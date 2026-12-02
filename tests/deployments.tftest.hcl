##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

mock_provider "azurerm" {}

run "web_app_package" {
  command = plan

  module {
    source = "./modules/webapp"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22-lts" }
    }
    artifact = { package_path = abspath("tests/fixtures/package.zip") }
  }

  assert {
    condition     = azurerm_storage_blob.package[0].name == "example-release/${filesha256("tests/fixtures/package.zip")}.zip"
    error_message = "Web App ZIP must be content-addressed."
  }

  assert {
    condition     = azurerm_linux_web_app.this.https_only && !azurerm_linux_web_app.this.webdeploy_publish_basic_authentication_enabled
    error_message = "Web App must require HTTPS and must not enable basic deployment auth."
  }
}

run "web_app_image" {
  command = plan

  module {
    source = "./modules/webapp"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group  = "deploy-rg"
      location        = "eastus"
      service_plan_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id     = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
    }
    artifact = { image = "sample.azurecr.io/apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
  }

  assert {
    condition     = length(azurerm_storage_blob.package) == 0 && azurerm_linux_web_app.this.site_config[0].application_stack[0].docker_image_name == "apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    error_message = "Web App image must retain its digest without staging a ZIP."
  }
}

run "web_app_without_artifact" {
  command = plan

  module {
    source = "./modules/webapp"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22-lts" }
    }
  }

  expect_failures = [azurerm_linux_web_app.this]
}

run "functions_package" {
  command = plan

  module {
    source = "./modules/function"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      storage_account_name           = "examplehost"
      storage_identity_client_id     = "00000000-0000-0000-0000-000000000002"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22" }
    }
    artifact = { package_path = abspath("tests/fixtures/package.zip") }
  }

  assert {
    condition     = azurerm_storage_blob.package[0].name == "example-release/${filesha256("tests/fixtures/package.zip")}.zip"
    error_message = "Function ZIP must be content-addressed."
  }

  assert {
    condition     = azurerm_linux_function_app.this.storage_uses_managed_identity && azurerm_linux_function_app.this.https_only
    error_message = "Functions must use identity-based host storage and HTTPS."
  }
}

run "functions_without_package" {
  command = plan

  module {
    source = "./modules/function"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      storage_account_name           = "examplehost"
      storage_identity_client_id     = "00000000-0000-0000-0000-000000000002"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22" }
    }
  }

  expect_failures = [azurerm_linux_function_app.this]
}

run "container_app_digest" {
  command = plan

  module {
    source = "./modules/containerapp"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group               = "deploy-rg"
      container_app_environment_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.App/managedEnvironments/example-environment"
      identity_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      registry_server              = "sample.azurecr.io"
      target_port                  = 8080
      external_ingress             = true
    }
    artifact = { image = "sample.azurecr.io/apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
  }

  assert {
    condition     = azurerm_container_app.this.template[0].container[0].image == "sample.azurecr.io/apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    error_message = "The OCI artifact must be deployed by digest."
  }

  assert {
    condition     = azurerm_container_app.this.ingress[0].target_port == 8080
    error_message = "The specified ingress port must be exposed."
  }
}

run "container_app_rejects_tag" {
  command = plan

  module {
    source = "./modules/containerapp"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group               = "deploy-rg"
      container_app_environment_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.App/managedEnvironments/example-environment"
      identity_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      registry_server              = "sample.azurecr.io"
      target_port                  = 8080
      external_ingress             = true
    }
    artifact = { image = "sample.azurecr.io/apps/example:mutable" }
  }

  expect_failures = [azurerm_container_app.this]
}

run "static_site" {
  command = plan

  module {
    source = "./modules/static"
  }

  variables {
    release_name = "example-release"
    settings = {
      storage_account_name = "examplesite"
      storage_account_id   = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Storage/storageAccounts/examplesite"
    }
    artifact = { static_dir = abspath("tests/fixtures/site") }
  }

  assert {
    condition     = toset(keys(azurerm_storage_blob.asset)) == toset(["index.html", "assets/script.js"])
    error_message = "The managed asset inventory must preserve paths."
  }

  assert {
    condition     = azurerm_storage_blob.asset["assets/script.js"].content_type == "text/javascript" && azurerm_storage_blob.asset["assets/script.js"].storage_container_name == "$web"
    error_message = "Site files must have the correct MIME type in the web container."
  }
}

run "static_missing_directory" {
  command = plan

  module {
    source = "./modules/static"
  }

  variables {
    release_name = "example-release"
    settings = {
      storage_account_name = "examplesite"
      storage_account_id   = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Storage/storageAccounts/examplesite"
    }
  }

  expect_failures = [azurerm_storage_account_static_website.this]
}

run "apim_import" {
  command = plan

  module {
    source = "./modules/apim"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group       = "deploy-rg"
      api_management_name  = "example-apim"
      path                 = "example"
      policy_xml           = "<policies><inbound><base /></inbound><backend><base /></backend><outbound><base /></outbound><on-error><base /></on-error></policies>"
      required_product_ids = ["internal", "partners"]
    }
    artifact = { openapi_path = abspath("tests/fixtures/openapi.json") }
  }

  assert {
    condition     = azurerm_api_management_api.this.import[0].content_value == file("tests/fixtures/openapi.json")
    error_message = "APIM must consume the packaged OpenAPI locally."
  }

  assert {
    condition = (
      azurerm_api_management_api.this.api_management_name == "example-apim" &&
      azurerm_api_management_api.this.resource_group_name == "deploy-rg" &&
      azurerm_api_management_api_policy.this[0].api_name == azurerm_api_management_api.this.name &&
      azurerm_api_management_api_policy.this[0].xml_content == var.settings.policy_xml
    )
    error_message = "The module must bind the policy to this API on the specified existing APIM service."
  }

  assert {
    condition = (
      toset(keys(data.azurerm_api_management_product.required)) == toset(["internal", "partners"]) &&
      alltrue([for id, product in data.azurerm_api_management_product.required :
        product.product_id == id &&
        product.api_management_name == "example-apim" &&
        product.resource_group_name == "deploy-rg"
      ])
    )
    error_message = "Prerequisite product IDs must be checked read-only on the same APIM service as the API."
  }
}

run "apim_without_policy" {
  command = plan

  module {
    source = "./modules/apim"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group      = "deploy-rg"
      api_management_name = "example-apim"
      path                = "example"
    }
    artifact = { openapi_path = abspath("tests/fixtures/openapi.json") }
  }

  assert {
    condition = (
      length(azurerm_api_management_api_policy.this) == 0 &&
      length(data.azurerm_api_management_product.required) == 0
    )
    error_message = "With no API policy or required product IDs configured, a plain API publication must not add either."
  }
}

run "apim_missing_spec" {
  command = plan

  module {
    source = "./modules/apim"
  }

  variables {
    release_name = "example-release"
    settings = {
      resource_group      = "deploy-rg"
      api_management_name = "example-apim"
      path                = "example"
      policy_xml          = "<policies><inbound><base /></inbound><backend><base /></backend><outbound><base /></outbound><on-error><base /></on-error></policies>"
    }
  }

  expect_failures = [azurerm_api_management_api.this]
}
