variable "confident_gcp_project_id" {
  type = string
}

variable "confident_gcp_region" {
  type    = string
  default = "us-central1"
}

variable "confident_network_name" {
  type = string
}

variable "confident_subnetwork_name" {
  type = string
}

variable "confident_ip_range_pods" {
  type = string
}

variable "confident_ip_range_services" {
  type = string
}

variable "confident_ar_repository_name" {
  description = "Artifact Registry repository holding the mirrored code sandbox image."
  type        = string
}

variable "confident_public_access_cidrs" {
  description = "Networks allowed to reach the GKE control plane, such as your office or VPN egress."
  type        = list(string)
}

variable "confident_gke_admin_user" {
  type    = string
  default = ""
}
