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

  confident_gcp_project_id     = var.confident_gcp_project_id
  confident_gcp_region         = var.confident_gcp_region
  confident_availability_zones = ["${var.confident_gcp_region}-a", "${var.confident_gcp_region}-b"]
  confident_network_name       = var.confident_network_name
  confident_network_id         = "projects/${var.confident_gcp_project_id}/global/networks/${var.confident_network_name}"
  confident_subnetwork_name    = var.confident_subnetwork_name
  confident_ip_range_pods      = var.confident_ip_range_pods
  confident_ip_range_services  = var.confident_ip_range_services

  confident_public_gke            = true
  confident_code_executor_enabled = false
}
