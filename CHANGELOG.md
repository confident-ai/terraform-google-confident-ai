# Changelog

## 0.2.0 (2026-12-20)

### Features

- Add an exports bucket and an ingestion bucket, both created by default (`confident_exports_bucket_enabled`, `confident_exports_bucket`, `confident_ingestion_bucket_enabled`, `confident_ingestion_bucket`) with the same settings and Workload Identity access as the existing buckets. A random suffix keeps their names globally unique; existing bucket names do not change. New outputs `exports_bucket` and `ingestion_bucket`.
- Delete objects in the ingestion bucket after `confident_ingestion_bucket_expiration_days` (default 1).
- Build `helm_values` with `yamlencode` from everything the module provisions: service account annotation, every bucket, managed Redis, the code executor, External Secrets for Secret Manager and ClickHouse backups. It never carries secret values.
- Limit the public GKE control plane to `confident_public_access_cidrs` (default `["0.0.0.0/0"]`, the previous behaviour).
- Protect the GKE cluster from deletion by default (`confident_gke_deletion_protection`, default `true`).
- Turn on Cloud SQL deletion protection by default (`confident_cloudsql_deletion_protection` now defaults to `true`).
- Add runnable `examples/quickstart` and `examples/complete`.

### Bug Fixes

- Set `maxmemory-policy` to `noeviction` on Memorystore so queued jobs are never evicted. Applied in place.

### Miscellaneous

- Declare the `google-beta` provider the GKE module already uses.
- CI for fmt, validate, tflint, trivy, terraform-docs and `terraform test` with mock providers; releases through release-please.

## 0.1.3

- Update GKE to 1.35.

## 0.1.2

- Same code as 0.1.1.

## 0.1.1

- Grant the app service account bucket access through Workload Identity.

## 0.1.0

- First release.
