##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

output "id" {
  description = "ARM resource ID."
  value       = azurerm_linux_function_app.this.id
}

output "hostname" {
  description = "Default application hostname."
  value       = azurerm_linux_function_app.this.default_hostname
}
