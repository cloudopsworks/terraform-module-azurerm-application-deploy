# Azure target contracts

## Blueprint contract

- Use one release name and one state per application, target, and environment. A preview must use different state and Azure resource names. The Static website also requires a separate account per preview because there is exactly one `$web` container and website configuration per account.
- Blueprint supplies the Azure provider, OIDC/session credentials, and backend. The local artifact paths must be absolute and available in the same runner for plan and apply. Do not put secrets in artifact metadata, settings, or versioned YAML: Terraform state can expose configured values. In App Service/Functions, use Key Vault references and grant the workload identity access outside these modules.
- Plan/apply expects the correct build output. For a saved destroy plan, the caller uses `artifact = { destroy = true }` with the original target settings; no ZIP, spec, image, or static content is needed. Do not pass this marker to a normal plan or apply independent of a destroy plan.
- Pin the module source to a reviewed published revision and select one submodule, e.g. `git::https://github.com/cloudopsworks/terraform-module-azurerm-application-deploy.git//modules/containerapp?ref=<release>`.

## Terragrunt scaffold for standalone use

Blueprint consumers already have authored target input files; do not scaffold a second deployment for those apps. Standalone Terragrunt operators can scaffold a target in an existing Terragrunt hierarchy:

```sh
mkdir -p dev/eastus/apps/containerapp
cd dev/eastus/apps/containerapp
terragrunt scaffold 'github.com/cloudopsworks/terraform-module-azurerm-application-deploy//modules/containerapp?ref=<release>'
```

The generated unit loads `inputs.yaml` and passes `release_name`, `settings`, and `artifact` directly to the selected target. Supply the root configuration and credentials separately. Each submodule includes an annotated input example in its `.boilerplate/inputs.yaml`; generated output is intended for the selected target only.

## Web App and Functions

For ZIP deployments, provision a private package storage container. Enable `storage_use_azuread = true` on the AzureRM provider, grant the deployment principal **Storage Blob Data Contributor** at the package scope, and grant the workload's user-assigned identity **Storage Blob Data Reader**. The application uses an identity-authenticated Blob URL, never a long-lived SAS. Ensure network access for the runner and the app. Updates replace the package Blob by content hash; redeploy an earlier build from the artifact store to roll back.

Web App uses a Linux App Service plan and exactly one built-in stack version (`node_version`, `python_version`, `dotnet_version`, or `php_version`) for ZIP mode. Build the ZIP before deployment; Azure does not build it. For Java and other stacks use a compatible container image. In image mode, omit built-in runtime settings. For a private ACR image, supply the attached identity's client ID in `registry_identity_client_id` and grant it the applicable ACR pull role.

Functions ZIP uses Functions v4 on **Dedicated or Elastic Premium Linux**, not Flex Consumption or a Linux Consumption runtime. The user-assigned identity needs host storage permissions independently of its package container permissions. Use the identity's client ID for `storage_identity_client_id`; see [Microsoft's identity-based AzureWebJobsStorage role guidance](https://learn.microsoft.com/azure/azure-functions/functions-reference#connecting-to-host-storage-with-an-identity) and grant workload-trigger-specific access separately. Configure the Functions runtime using the module's `runtime` keys instead of overriding reserved app settings. After a successful apply, Blueprint calls the ARM **Sync Function Triggers** action on the function app's `id`. A standalone caller must also sync on initial deployment and when the external ZIP URL changes; authorize `Microsoft.Web/sites/syncfunctiontriggers/action`.

## Container Apps and Static Website

Container Apps uses one revision with an image referenced by SHA-256. Configure a matching `registry_server` and an attached user-assigned identity with pull permission to use a private ACR. Without `target_port` there is no ingress; specify it and enable `external_ingress` to make the app externally reachable.

Static Website enables the native Azure Storage website and manages all files from the prepared directory as individual blobs in `$web`. Files removed from the build are removed on the next apply. The deployment principal needs permission for the account-level website configuration and the Blob data plane. Do not point at an existing `$web` with content you don't want this stack to own. Static assets on this endpoint are public; do not include secrets. A CDN, custom domain, or authenticated site belongs outside this module.

## API Management

Supply a complete local OpenAPI 3 JSON (`openapi+json`) or YAML (`openapi`) or Swagger JSON (`swagger-json`) artifact. The module manages only the API's primary revision (`1`) and optional API-level policy XML on an existing APIM service. Import an existing API or API policy into its exact address if adopting an existing deployment. A separate platform Terragrunt project owns the APIM service, global policies, shared products, and product assignments. Additional revision promotion and operation-level policies are outside this module. Use an HTTPS backend (`service_url`).

Optional `required_product_ids` lists product IDs, not display names. Publishing checks that each listed product exists on the specified APIM service; a missing or unreadable product fails the plan. The publishing identity therefore needs APIM product read permission if this list is populated. This check does not create products or assign the API to them, and it is skipped during destroy.

**Handoff from earlier review builds:** Remove `product_ids` from app inputs. If the old app state tracked `azurerm_api_management_product_api.this` instances, back up the state and use a **normal upgrade plan** first. Review that the plan forgets those addresses without deleting their live links, then apply the upgrade before attempting a destroy. Do not use a destroy plan for the handoff: both engines can plan to delete a legacy link that is still in the app state. After the app state relinquishes the addresses, import the existing links into the separate platform state if that project should manage them. Do not manage an assignment from both states. This APIM submodule requires Terraform or OpenTofu 1.10 or newer. Deleting the published API itself can remove its associations in Azure.
