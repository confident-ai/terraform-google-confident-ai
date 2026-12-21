mock_provider "google" {
  source = "./tests/mocks"
}
mock_provider "google-beta" {}
mock_provider "random" {}

override_module {
  target = module.gke.module.gke
  outputs = {
    name     = "confidentai-stage-gke"
    endpoint = "203.0.113.10"
  }
}

override_resource {
  target = module.storage.random_id.bucket_suffix
  values = {
    hex = "a1b2c3"
  }
}

variables {
  confident_gcp_project_id     = "acme-prod"
  confident_network_name       = "acme-vpc"
  confident_network_id         = "projects/acme-prod/global/networks/acme-vpc"
  confident_subnetwork_name    = "acme-gke"
  confident_ip_range_pods      = "acme-pods"
  confident_ip_range_services  = "acme-services"
  confident_ar_repository_name = "confident"
}

run "root_outputs_unchanged" {
  command = plan

  assert {
    condition     = output.cluster_name == "confidentai-stage-gke"
    error_message = "cluster_name must come from the GKE module"
  }

  assert {
    condition     = output.configure_kubectl == "gcloud container clusters get-credentials confidentai-stage-gke --region us-central1 --project acme-prod"
    error_message = "configure_kubectl must not change"
  }
}

run "public_access_cidrs_accepts_cidrs" {
  command = plan

  variables {
    confident_public_gke          = true
    confident_public_access_cidrs = ["203.0.113.0/24", "198.51.100.7/32"]
  }
}

run "public_access_cidrs_rejects_invalid_entries" {
  command = plan

  variables {
    confident_public_gke          = true
    confident_public_access_cidrs = ["not-a-cidr"]
  }

  expect_failures = [var.confident_public_access_cidrs]
}
