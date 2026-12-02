##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

output "id" {
  description = "ARM resource ID of the dedicated Storage static website."
  value       = azurerm_storage_account_static_website.this.id
}
