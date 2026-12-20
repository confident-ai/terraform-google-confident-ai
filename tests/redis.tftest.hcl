mock_provider "google" {
  source = "./tests/mocks"
}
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

run "no_memorystore_by_default" {
  module {
    source = "./modules/storage"
  }

  assert {
    condition     = length(google_redis_instance.this) == 0 && output.redis_url == null
    error_message = "Memorystore stays off by default"
  }
}

run "memorystore_never_evicts" {
  module {
    source = "./modules/storage"
  }

  variables {
    confident_managed_redis_enabled = true
  }

  assert {
    condition     = google_redis_instance.this[0].redis_configs == tomap({ "maxmemory-policy" = "noeviction" })
    error_message = "Memorystore must use the noeviction policy"
  }

  assert {
    condition     = output.redis_url == "redis://10.10.1.4:6379"
    error_message = "redis_url must point at the instance"
  }
}
