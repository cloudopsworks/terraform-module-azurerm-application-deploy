##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

output "id" {
  description = "ARM resource ID for the deployed Container App."
  value       = azurerm_container_app.this.id
}

output "hostname" {
  description = "Stable HTTP hostname when ingress is configured."
  value       = try(azurerm_container_app.this.ingress[0].fqdn, null)
}
