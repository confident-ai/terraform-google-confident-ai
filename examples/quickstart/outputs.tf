output "configure_kubectl" {
  value = module.confident_ai.configure_kubectl
}

output "database_url" {
  value     = module.confident_ai.database_url
  sensitive = true
}

output "helm_values" {
  value = module.confident_ai.helm_values
}
