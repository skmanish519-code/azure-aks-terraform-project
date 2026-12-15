output "web_app_id" {
  description = "Web app ID."
  value       = azurerm_linux_web_app.this.id
}

output "web_app_default_hostname" {
  description = "Default hostname of the web app (the Application Gateway backend)."
  value       = azurerm_linux_web_app.this.default_hostname
}

output "function_app_id" {
  description = "Function app ID."
  value       = azurerm_linux_function_app.this.id
}

output "service_plan_id" {
  description = "App Service plan ID."
  value       = azurerm_service_plan.this.id
}
