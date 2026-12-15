output "apim_id" {
  description = "API Management ID (null when disabled)."
  value       = var.enable_apim ? azurerm_api_management.this[0].id : null
}

output "apim_gateway_url" {
  description = "API Management gateway URL (null when disabled)."
  value       = var.enable_apim ? azurerm_api_management.this[0].gateway_url : null
}

output "servicebus_namespace_id" {
  description = "Service Bus namespace ID."
  value       = azurerm_servicebus_namespace.this.id
}

output "eventgrid_topic_id" {
  description = "Event Grid topic ID."
  value       = azurerm_eventgrid_topic.this.id
}

output "eventgrid_topic_endpoint" {
  description = "Event Grid topic endpoint."
  value       = azurerm_eventgrid_topic.this.endpoint
}

output "logic_app_id" {
  description = "Logic App workflow ID."
  value       = azurerm_logic_app_workflow.payments_intake.id
}
