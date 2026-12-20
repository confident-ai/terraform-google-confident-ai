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

run "new_buckets_on_by_default" {
  module {
    source = "./modules/storage"
  }

  assert {
    condition     = output.exports_bucket == "confidentai-stage-exports-a1b2c3-bucket"
    error_message = "exports bucket name is ${output.exports_bucket}"
  }

  assert {
    condition     = output.ingestion_bucket == "confidentai-stage-ingestion-a1b2c3-bucket"
    error_message = "ingestion bucket name is ${output.ingestion_bucket}"
  }

  assert {
    condition = alltrue([
      for key in ["exports", "ingestion"] :
      google_storage_bucket.this[key].uniform_bucket_level_access &&
      google_storage_bucket.this[key].public_access_prevention == "enforced" &&
      google_storage_bucket.this[key].versioning[0].enabled &&
      google_storage_bucket.this[key].location == "us-central1" &&
      google_storage_bucket.this[key].project == "acme-prod"
    ])
    error_message = "new buckets must match the existing bucket settings"
  }

  assert {
    condition = alltrue([
      for key in ["exports", "ingestion"] :
      google_storage_bucket_iam_member.app[key].role == "roles/storage.objectAdmin" &&
      google_storage_bucket_iam_member.app[key].member == "serviceAccount:${google_service_account.app.email}"
    ])
    error_message = "the app service account must get objectAdmin on the new buckets"
  }
}

run "new_buckets_can_be_disabled" {
  module {
    source = "./modules/storage"
  }

  variables {
    confident_exports_bucket_enabled   = false
    confident_ingestion_bucket_enabled = false
  }

  assert {
    condition     = output.exports_bucket == null && output.ingestion_bucket == null
    error_message = "disabled buckets must output null"
  }

  assert {
    condition     = length(random_id.bucket_suffix) == 0
    error_message = "no suffix is needed without the new buckets"
  }

  assert {
    condition     = keys(google_storage_bucket.this) == ["payloads", "test_cases"]
    error_message = "only the test cases and payloads buckets remain"
  }
}

run "custom_name_parts" {
  module {
    source = "./modules/storage"
  }

  variables {
    confident_exports_bucket   = "exp"
    confident_ingestion_bucket = "ing"
  }

  assert {
    condition     = output.exports_bucket == "confidentai-stage-exp-a1b2c3-bucket" && output.ingestion_bucket == "confidentai-stage-ing-a1b2c3-bucket"
    error_message = "custom name parts must be used"
  }
}
