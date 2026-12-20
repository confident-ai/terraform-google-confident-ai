mock_resource "google_service_account" {
  defaults = {
    name  = "projects/acme-prod/serviceAccounts/cai-s-app-sa@acme-prod.iam.gserviceaccount.com"
    email = "cai-s-app-sa@acme-prod.iam.gserviceaccount.com"
  }
}

mock_resource "google_sql_database_instance" {
  defaults = {
    private_ip_address = "10.10.0.3"
  }
}

mock_resource "google_redis_instance" {
  defaults = {
    host = "10.10.1.4"
    port = 6379
  }
}

mock_resource "google_cloud_run_v2_service" {
  defaults = {
    uri = "https://confidentai-stage-codesandbox-abc123-uc.a.run.app"
  }
}

mock_resource "google_secret_manager_secret" {
  defaults = {
    name = "projects/acme-prod/secrets/confidentai-stage-confident-secret"
  }
}
