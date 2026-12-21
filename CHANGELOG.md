# Changelog

## [0.3.0](https://github.com/confident-ai/terraform-google-confident-ai/compare/0.2.0...0.3.0) (2026-12-21)


### Features

* 0.2.0 exports and ingestion buckets, noeviction Redis, full helm_values, CI ([8851b68](https://github.com/confident-ai/terraform-google-confident-ai/commit/8851b682380b987c59fa26b26e361dc3854f4766))
* add a complete example with every optional resource ([4dbc68f](https://github.com/confident-ai/terraform-google-confident-ai/commit/4dbc68fa6a015430f115f0a643780e71e2cc7a6a))
* add exports and ingestion buckets to the storage module ([f45cdde](https://github.com/confident-ai/terraform-google-confident-ai/commit/f45cdded9374a92631f6f7ef9323478857cb0f84))
* build helm_values with yamlencode from everything the module provisions ([5917224](https://github.com/confident-ai/terraform-google-confident-ai/commit/591722419c4738e7873cdac9f8fed259786b0244))
* expire objects in the ingestion bucket ([454fc06](https://github.com/confident-ai/terraform-google-confident-ai/commit/454fc062478e9eba8eea360f0d9425d97a153048))
* expose the exports and ingestion buckets from the root module ([97a7c6b](https://github.com/confident-ai/terraform-google-confident-ai/commit/97a7c6bfd2e5cdcd61dfa0ca5b28095d5ab1c2e3))
* limit the public GKE control plane to confident_public_access_cidrs ([4986c53](https://github.com/confident-ai/terraform-google-confident-ai/commit/4986c53fbed99083253b60367ba6f60b26484f58))
* protect the GKE cluster from deletion by default ([928852c](https://github.com/confident-ai/terraform-google-confident-ai/commit/928852ce257002f6c10b676772b10cff437f2a57))
* turn on Cloud SQL deletion protection by default ([af37984](https://github.com/confident-ai/terraform-google-confident-ai/commit/af3798456de80f3621e384af364ce60c2753fe6f))
* turn the quickstart into a runnable example with a README ([0e2c833](https://github.com/confident-ai/terraform-google-confident-ai/commit/0e2c83375fa707768a0491b401ca1add183dc1cd))
* update GKE to v1.35 ([c4c2e9c](https://github.com/confident-ai/terraform-google-confident-ai/commit/c4c2e9cbe20e8aafa8d5e84380a694bae2c2a342))


### Bug Fixes

* bucket access via workload identity ([d3fcb8e](https://github.com/confident-ai/terraform-google-confident-ai/commit/d3fcb8e1f4fb2229096700fccca20d22f8e82f97))
* set noeviction on Memorystore so queued jobs are never evicted ([15075bb](https://github.com/confident-ai/terraform-google-confident-ai/commit/15075bb057185684008318d76f40d529ba08458f))
* validate confident_ingestion_bucket_expiration_days at the root ([a90fbd7](https://github.com/confident-ai/terraform-google-confident-ai/commit/a90fbd70e76555783454ad758521f9e7248c6d42))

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
