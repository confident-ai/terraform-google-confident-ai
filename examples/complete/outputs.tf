output "configure_kubectl" {
  value = module.confident_ai.configure_kubectl
}

output "database_url" {
  value     = module.confident_ai.database_url
  sensitive = true
}

output "eso_service_account_email" {
  value = module.confident_ai.eso_service_account_email
}

output "secret_manager_secret_id" {
  value = module.confident_ai.secret_manager_secret_id
}

output "helm_values" {
  value = module.confident_ai.helm_values
}
