mock_provider "google" {
  source = "./tests/mocks"
}
mock_provider "google-beta" {}
mock_provider "random" {}

override_resource {
  target = random_id.bucket_suffix
  values = {
    hex = "a1b2c3"
  }
}

variables {
  confident_gcp_project_id = "acme-prod"
  confident_gcp_region     = "us-central1"
  confident_network_id     = "projects/acme-prod/global/networks/acme-vpc"
}

run "storage_names_unchanged" {
  module {
    source = "./modules/storage"
  }

  variables {
    confident_clickhouse_backup_bucket_enabled = true
    confident_create_secret_manager            = true
    confident_managed_redis_enabled            = true
  }

  assert {
    condition     = google_sql_database_instance.this.name == "dgcpdposcais001"
    error_message = "the Cloud SQL instance name must not change"
  }

  assert {
    condition = (
      google_storage_bucket.this["test_cases"].name == "confidentai-stage-testcases-bucket" &&
      google_storage_bucket.this["payloads"].name == "confidentai-stage-payloads-bucket" &&
      google_storage_bucket.this["clickhouse_backup"].name == "confidentai-stage-chbackups-bucket"
    )
    error_message = "existing bucket names must not change"
  }

  assert {
    condition     = google_service_account.app.account_id == "cai-s-app-sa" && google_service_account.eso[0].account_id == "cai-s-eso-sa"
    error_message = "service account ids must not change"
  }

  assert {
    condition     = google_secret_manager_secret.app[0].secret_id == "confidentai-stage-confident-secret"
    error_message = "the secret id must not change"
  }

  assert {
    condition     = google_redis_instance.this[0].name == "confidentai-stage-redis"
    error_message = "the Memorystore name must not change"
  }

  assert {
    condition     = google_compute_global_address.psa[0].name == "confidentai-stage-psa"
    error_message = "the private service access range name must not change"
  }
}

run "cloudsql_deletion_protection_on_by_default" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = google_sql_database_instance.this.deletion_protection == true
    error_message = "Cloud SQL deletion protection must default to true"
  }
}

run "cloudsql_deletion_protection_can_be_disabled" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_cloudsql_deletion_protection = false
  }

  assert {
    condition     = google_sql_database_instance.this.deletion_protection == false
    error_message = "Cloud SQL deletion protection must follow the input"
  }
}

run "function_names_unchanged" {
  module {
    source = "./modules/function"
  }

  variables {
    confident_ar_repository_name        = "confident"
    confident_app_service_account_email = "cai-s-app-sa@acme-prod.iam.gserviceaccount.com"
  }

  assert {
    condition     = google_cloud_run_v2_service.this.name == "confidentai-stage-codesandbox"
    error_message = "the Cloud Run service name must not change"
  }

  assert {
    condition     = google_service_account.this.account_id == "cai-s-sandbox-sa"
    error_message = "the sandbox service account id must not change"
  }
}

run "gke_names_unchanged" {
  command = plan

  module {
    source = "./modules/gke"
  }

  override_module {
    target = module.gke
    outputs = {
      name     = "confidentai-stage-gke"
      endpoint = "203.0.113.10"
    }
  }

  variables {
    confident_availability_zones = ["us-central1-a", "us-central1-b"]
    confident_network_name       = "acme-vpc"
    confident_subnetwork_name    = "acme-gke"
    confident_ip_range_pods      = "acme-pods"
    confident_ip_range_services  = "acme-services"
  }

  assert {
    condition     = google_service_account.node.account_id == "cai-s-gke-node-sa"
    error_message = "the GKE node service account id must not change"
  }
}
