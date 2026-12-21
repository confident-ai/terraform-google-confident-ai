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

run "defaults" {
  assert {
    condition = yamldecode(output.helm_values).serviceAccount == {
      create = true
      name   = "confident"
      annotations = {
        "iam.gke.io/gcp-service-account" = "cai-s-app-sa@acme-prod.iam.gserviceaccount.com"
      }
    }
    error_message = "serviceAccount must carry the Workload Identity annotation"
  }

  assert {
    condition     = yamldecode(output.helm_values).config.cloudProvider == "GCP"
    error_message = "config.cloudProvider must be GCP"
  }

  assert {
    condition = yamldecode(output.helm_values).storage == {
      testCasesBucket = "confidentai-stage-testcases-bucket"
      payloadsBucket  = "confidentai-stage-payloads-bucket"
      exportsBucket   = "confidentai-stage-exports-a1b2c3-bucket"
      ingestionBucket = "confidentai-stage-ingestion-a1b2c3-bucket"
      gcp = {
        projectId = "acme-prod"
        region    = "us-central1"
      }
    }
    error_message = "storage must list every bucket and the project"
  }

  assert {
    condition = yamldecode(output.helm_values).codeExecutor == {
      provider = "GCP_CLOUD_FUNCTIONS"
      gcp = {
        functionUrl = "https://confidentai-stage-codesandbox-abc123-uc.a.run.app"
      }
    }
    error_message = "codeExecutor must point at the Cloud Run sandbox"
  }

  assert {
    condition = alltrue([
      for key in ["redis", "secrets", "clickhouse"] :
      !contains(keys(yamldecode(output.helm_values)), key)
    ])
    error_message = "optional blocks stay out when their resources are off"
  }
}

run "everything_enabled" {
  variables {
    confident_managed_redis_enabled            = true
    confident_create_secret_manager            = true
    confident_clickhouse_backup_bucket_enabled = true
  }

  assert {
    condition = yamldecode(output.helm_values).redis == {
      internal    = false
      externalUrl = "redis://10.10.1.4:6379"
    }
    error_message = "redis must use Memorystore"
  }

  assert {
    condition = yamldecode(output.helm_values).secrets == {
      externalSecrets = {
        enabled     = true
        provider    = "gcpsm"
        createStore = true
        remoteKey   = "confidentai-stage-confident-secret"
        serviceAccountRef = {
          name      = "external-secrets-sa"
          namespace = "confident-ai"
        }
        gcp = {
          projectId       = "acme-prod"
          clusterLocation = "us-central1"
          clusterName     = "confidentai-stage-gke"
        }
      }
    }
    error_message = "externalSecrets must read Secret Manager"
  }

  assert {
    condition = yamldecode(output.helm_values).clickhouse == {
      backup = {
        enabled  = true
        provider = "gcs"
        gcs = {
          bucket = "confidentai-stage-chbackups-bucket"
        }
      }
    }
    error_message = "clickhouse backups must target the backup bucket"
  }
}

run "minimal" {
  variables {
    confident_code_executor_enabled    = false
    confident_exports_bucket_enabled   = false
    confident_ingestion_bucket_enabled = false
  }

  assert {
    condition     = !contains(keys(yamldecode(output.helm_values)), "codeExecutor")
    error_message = "codeExecutor stays out when the sandbox is off"
  }

  assert {
    condition = alltrue([
      for key in ["exportsBucket", "ingestionBucket"] :
      !contains(keys(yamldecode(output.helm_values).storage), key)
    ])
    error_message = "disabled buckets stay out of storage"
  }
}

run "no_secret_values" {
  variables {
    confident_psql_password         = "Sup3rSecretPassw0rd"
    confident_managed_redis_enabled = true
    confident_create_secret_manager = true
  }

  assert {
    condition     = !strcontains(output.helm_values, "Sup3rSecretPassw0rd") && !strcontains(output.helm_values, "DATABASE_URL") && !strcontains(output.helm_values, "postgresql://")
    error_message = "helm_values must never carry secrets"
  }
}
