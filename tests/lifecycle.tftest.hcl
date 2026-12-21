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

run "ingestion_objects_expire_after_one_day" {
  module {
    source = "./modules/storage"
  }

  assert {
    condition     = length(google_storage_bucket.this["ingestion"].lifecycle_rule) == 2
    error_message = "the ingestion bucket needs one rule for live and one for noncurrent objects"
  }

  assert {
    condition = alltrue([
      for rule in google_storage_bucket.this["ingestion"].lifecycle_rule :
      alltrue([for action in rule.action : action.type == "Delete"])
    ])
    error_message = "ingestion lifecycle rules must delete"
  }

  assert {
    condition = anytrue([
      for rule in google_storage_bucket.this["ingestion"].lifecycle_rule :
      anytrue([for condition in rule.condition : condition.age == 1])
    ])
    error_message = "live objects must expire after one day"
  }

  assert {
    condition = anytrue([
      for rule in google_storage_bucket.this["ingestion"].lifecycle_rule :
      anytrue([for condition in rule.condition : condition.days_since_noncurrent_time == 1])
    ])
    error_message = "noncurrent objects must expire after one day"
  }
}

run "expiration_is_configurable" {
  module {
    source = "./modules/storage"
  }

  variables {
    confident_ingestion_bucket_expiration_days = 3
  }

  assert {
    condition = alltrue([
      anytrue([
        for rule in google_storage_bucket.this["ingestion"].lifecycle_rule :
        anytrue([for condition in rule.condition : condition.age == 3])
      ]),
      anytrue([
        for rule in google_storage_bucket.this["ingestion"].lifecycle_rule :
        anytrue([for condition in rule.condition : condition.days_since_noncurrent_time == 3])
      ]),
    ])
    error_message = "expiration days must follow the input"
  }
}

run "other_buckets_have_no_lifecycle_rules" {
  module {
    source = "./modules/storage"
  }

  variables {
    confident_clickhouse_backup_bucket_enabled = true
  }

  assert {
    condition = alltrue([
      for key in ["test_cases", "payloads", "exports", "clickhouse_backup"] :
      length(google_storage_bucket.this[key].lifecycle_rule) == 0
    ])
    error_message = "only the ingestion bucket expires objects"
  }
}

run "expiration_must_be_positive" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_ingestion_bucket_expiration_days = 0
  }

  expect_failures = [var.confident_ingestion_bucket_expiration_days]
}
