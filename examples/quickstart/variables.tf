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
