provider "google" {
  project = var.confident_gcp_project_id
  region  = var.confident_gcp_region
}

provider "google-beta" {
  project = var.confident_gcp_project_id
  region  = var.confident_gcp_region
}

module "confident_ai" {
  source = "../.."

  confident_environment      = "prod"
  confident_environment_code = "p"
  confident_tags = {
    team        = "ml-platform"
    cost-center = "evals"
  }

  confident_gcp_project_id     = var.confident_gcp_project_id
  confident_gcp_region         = var.confident_gcp_region
  confident_availability_zones = ["${var.confident_gcp_region}-a", "${var.confident_gcp_region}-b", "${var.confident_gcp_region}-c"]

  confident_network_name      = var.confident_network_name
  confident_network_id        = "projects/${var.confident_gcp_project_id}/global/networks/${var.confident_network_name}"
  confident_subnetwork_name   = var.confident_subnetwork_name
  confident_ip_range_pods     = var.confident_ip_range_pods
  confident_ip_range_services = var.confident_ip_range_services

  confident_public_gke              = true
  confident_public_access_cidrs     = var.confident_public_access_cidrs
  confident_gke_admin_user          = var.confident_gke_admin_user
  confident_gke_deletion_protection = true
  confident_node_machine_type       = "n2-standard-8"
  confident_node_group_min_size     = 3
  confident_node_group_desired_size = 4
  confident_node_group_max_size     = 10

  confident_psql_instance_class              = "db-custom-4-15360"
  confident_cloudsql_allocated_storage       = 100
  confident_cloudsql_backup_retention_period = 14
  confident_cloudsql_deletion_protection     = true

  confident_exports_bucket_enabled           = true
  confident_ingestion_bucket_enabled         = true
  confident_ingestion_bucket_expiration_days = 1
  confident_clickhouse_backup_bucket_enabled = true

  confident_code_executor_enabled = true
  confident_ar_repository_name    = var.confident_ar_repository_name

  confident_create_secret_manager = true

  confident_managed_redis_enabled = true
  confident_redis_tier            = "STANDARD_HA"
  confident_redis_memory_size_gb  = 5
}
