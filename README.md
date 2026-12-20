# Confident AI on GCP: Terraform

Terraform module that stands up the cloud infrastructure for a self-hosted [Confident AI](https://confident-ai.com) deployment on Google Cloud, ready for the `confident-ai` Helm chart. It creates a GKE cluster, a Cloud SQL PostgreSQL database, GCS buckets, and the IAM plumbing the app needs, using **GKE Workload Identity**, so there are no service-account keys.

> Registry: `confident-ai/confident-ai/google` · deploys into an **existing VPC network** (it never creates one).

## Architecture

![Confident AI on GCP](https://raw.githubusercontent.com/confident-ai/terraform-google-confident-ai/main/public/architecture.png)

Into a VPC network and subnet you already have, this module provisions:

- **GKE**: a regional, private cluster with a node pool and Workload Identity enabled. Protected from deletion by default.
- **Cloud SQL for PostgreSQL**: private IP, the app's primary database. Protected from deletion by default.
- **Cloud Storage**: GCS buckets for test cases, payloads, exports and ingestion (objects expire after a day), plus an optional ClickHouse backup bucket.
- **App identity**: a Google service account bound to the app's Kubernetes ServiceAccount through **Workload Identity** (keyless).
- **Code executor** _(optional, on by default)_: a Cloud Run sandbox for code-based metrics.
- **Secret Manager** _(optional)_: a secret + a Workload-Identity-bound service account for the External Secrets Operator.
- **Memorystore for Redis** _(optional)_: managed Redis instead of the in-cluster one, with `maxmemory-policy` set to `noeviction` so queued jobs are never dropped.

ClickHouse and Redis run inside the cluster by default (the Helm chart installs them). Cluster add-ons (ingress controller, cert-manager, External Secrets Operator) are environment choices and are **not** installed here, the module builds infrastructure only; the Helm chart deploys the application.

## Prerequisites

- `terraform` ≥ 1.5, the `gcloud` CLI (+ `gke-gcloud-auth-plugin`), `kubectl`, and `helm` ≥ 3.8.
- `gcloud auth application-default login`, and these APIs enabled: `container`, `sqladmin`, `servicenetworking`, `compute`, `iamcredentials`. Add `run`, `secretmanager` and `redis` for the optional pieces.
- An **existing VPC network** with a subnet that has **two secondary ranges** (pods + services) and Cloud NAT for the private nodes. Need to create one? See [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/gcp).

## Usage

```hcl
provider "google" {
  project = "my-gcp-project"
  region  = "us-central1"
}

module "confident_ai" {
  source  = "confident-ai/confident-ai/google"
  version = "~> 0.2"

  confident_gcp_project_id = "my-gcp-project"
  confident_gcp_region     = "us-central1"

  # your existing network
  confident_network_name      = "confident-prod-vpc"
  confident_network_id        = "projects/my-gcp-project/global/networks/confident-prod-vpc"
  confident_subnetwork_name   = "confident-prod-subnet"
  confident_ip_range_pods     = "confident-pods"
  confident_ip_range_services = "confident-services"

  # prod naming convention
  confident_environment      = "prod"
  confident_environment_code = "p"

  # reach the API from your machine (false = private-only), from these networks only
  confident_public_gke          = true
  confident_public_access_cidrs = ["203.0.113.0/24"]
}
```

```bash
terraform init
terraform apply
eval "$(terraform output -raw configure_kubectl)"   # point kubectl at the new cluster
```

Two runnable examples live in [`examples/`](./examples):

- [`quickstart`](./examples/quickstart): the smallest install, with Redis and ClickHouse in the cluster.
- [`complete`](./examples/complete): every optional piece on, including Memorystore, Secret Manager, the code executor and ClickHouse backups.

For an end-to-end walkthrough that also creates the network, see [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/gcp).

## Deploying the application

This module is infrastructure only. The `helm_values` output holds the chart values for everything it provisions, as YAML, and never any secret:

| Chart value                                                    | Set when                                     |
| -------------------------------------------------------------- | -------------------------------------------- |
| `config.cloudProvider: GCP`                                    | always                                       |
| `serviceAccount.annotations["iam.gke.io/gcp-service-account"]` | always                                       |
| `storage.testCasesBucket` / `storage.payloadsBucket`           | always                                       |
| `storage.exportsBucket` / `storage.ingestionBucket`            | the bucket is enabled (default)              |
| `storage.gcp.projectId` / `storage.gcp.region`                 | always                                       |
| `redis.internal: false` / `redis.externalUrl`                  | `confident_managed_redis_enabled = true`     |
| `codeExecutor.provider: GCP_CLOUD_FUNCTIONS` / `gcp.functionUrl` | `confident_code_executor_enabled = true`   |
| `secrets.externalSecrets` (`gcpsm`, store, `remoteKey`, cluster) | `confident_create_secret_manager = true`   |
| `clickhouse.backup` (`gcs`, bucket)                            | `confident_clickhouse_backup_bucket_enabled` |

Write it to a file and pass it to Helm before your own values file, which holds what Terraform does not know (URLs, ingress, license key, other secrets):

```bash
terraform output -raw helm_values > confident-infra.yaml

helm upgrade --install confident-ai <confident-ai-chart> \
  --namespace confident-ai --create-namespace \
  -f confident-infra.yaml \
  -f my-values.yaml \
  --set-string secrets.data.DATABASE_URL="$(terraform output -raw database_url)"
```

Install into the namespace named by `confident_service_account_namespace` (default `confident-ai`): the Workload Identity bindings point at it.

- **Secret Manager**: with `confident_create_secret_manager = true`, put `DATABASE_URL` and the other app secrets into the secret as one JSON object instead of `--set-string`, and annotate the External Secrets Operator ServiceAccount (`confident_eso_service_account_name` in that namespace) with `iam.gke.io/gcp-service-account: <eso_service_account_email>`.
- **ClickHouse backups**: the backup job writes to GCS through its S3 API, so it also needs `GCS_HMAC_KEY` and `GCS_HMAC_SECRET` in the app secret.

Full walkthrough (secrets, ingress, managed Redis, code executor): [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/gcp).

## Upgrading from 0.1.x to 0.2.0

0.2.0 replaces and destroys nothing in an existing install. Expect this `terraform plan`:

- **Created**: the exports and ingestion buckets with their IAM bindings, and a `random_id` that gives their names a unique suffix. Existing bucket names do not change. Set `confident_exports_bucket_enabled = false` or `confident_ingestion_bucket_enabled = false` to skip either.
- **Updated in place**:
  - Cloud SQL `deletion_protection` turns on. It is a Terraform-side flag; nothing changes on the instance.
  - GKE `deletion_protection` turns on, also Terraform-side only.
  - Memorystore (when enabled) gets `redis_configs = { maxmemory-policy = "noeviction" }`. Memorystore applies the setting without recreating the instance.
- **No change**: the public control plane keeps allowing `0.0.0.0/0` unless you set `confident_public_access_cidrs`.

Then:

1. Regenerate your chart values with `terraform output -raw helm_values` and upgrade the release, so the app starts using the new buckets.
2. To tear an install down later, set `confident_gke_deletion_protection = false` and `confident_cloudsql_deletion_protection = false`, apply, then destroy. Set both to `false` now if you want to keep the 0.1.x behaviour.

`helm_values` is now built with `yamlencode`: keys are quoted and ordered alphabetically, and it holds more values than before. The YAML it describes is a superset of the 0.1.x output.

## Development

```bash
terraform fmt -recursive
terraform init -backend=false && terraform validate
tflint --init && tflint --recursive --config "$PWD/.tflint.hcl"
trivy config --tf-exclude-downloaded-modules --skip-dirs '**/.terraform' --severity HIGH,CRITICAL .
terraform test
terraform-docs .
```

`terraform test` runs against mock providers and never touches Google Cloud. CI runs every check above on each pull request.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5 |
| google | >= 5.0 |
| google-beta | >= 5.0 |
| random | >= 3.5 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| function | ./modules/function | n/a |
| gke | ./modules/gke | n/a |
| storage | ./modules/storage | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| confident\_gcp\_project\_id | Google Cloud project to deploy into. | `string` | n/a | yes |
| confident\_ip\_range\_pods | Existing secondary range name for pods. | `string` | n/a | yes |
| confident\_ip\_range\_services | Existing secondary range name for services. | `string` | n/a | yes |
| confident\_network\_id | Existing VPC network self\_link/id (for Cloud SQL private IP). | `string` | n/a | yes |
| confident\_network\_name | Existing VPC network name (for GKE). | `string` | n/a | yes |
| confident\_subnetwork\_name | Existing subnetwork name for GKE nodes. | `string` | n/a | yes |
| confident\_application\_code | Short application code used in service account and instance names. | `string` | `"cai"` | no |
| confident\_application\_name | Application name used in resource names. | `string` | `"confidentai"` | no |
| confident\_ar\_repository\_name | Artifact Registry repo with the code-sandbox image. Required when confident\_code\_executor\_enabled=true. | `string` | `""` | no |
| confident\_availability\_zones | Zones for the GKE node pool. | `list(string)` | ```[ "us-central1-a", "us-central1-b" ]``` | no |
| confident\_clickhouse\_backup\_bucket\_enabled | Create a bucket for ClickHouse backups. | `bool` | `false` | no |
| confident\_clickhouse\_backup\_bucket\_name | Name part of the ClickHouse backup bucket. | `string` | `"chbackups"` | no |
| confident\_cloudsql\_allocated\_storage | Initial Cloud SQL disk size in GB. The disk grows automatically. | `number` | `20` | no |
| confident\_cloudsql\_backup\_retention\_period | Number of daily Cloud SQL backups to keep. | `number` | `7` | no |
| confident\_cloudsql\_deletion\_protection | Refuse to destroy the Cloud SQL instance. Set false before an intentional teardown. | `bool` | `true` | no |
| confident\_code\_executor\_enabled | Create the Cloud Run code executor. | `bool` | `true` | no |
| confident\_code\_executor\_image\_name | Image name within the Artifact Registry repo (mirror of confidentai/confident-code-sandbox-gcp). | `string` | `"confident-code-sandbox-gcp"` | no |
| confident\_code\_executor\_image\_tag | Tag of the code sandbox image. | `string` | `"latest"` | no |
| confident\_code\_executor\_memory | Memory limit of the code executor. | `string` | `"512Mi"` | no |
| confident\_code\_executor\_timeout\_seconds | Request timeout of the code executor in seconds. | `number` | `300` | no |
| confident\_create\_private\_service\_connection | Create the Private Services Access peering Cloud SQL and Memorystore need. Set false if the network already has one. | `bool` | `true` | no |
| confident\_create\_secret\_manager | Create an empty Secret Manager secret and a Workload Identity bound service account the External Secrets Operator reads it with. | `bool` | `false` | no |
| confident\_database\_type | Database type code in the Cloud SQL instance name. | `string` | `"pos"` | no |
| confident\_environment | Environment name used in resource names, such as prod. | `string` | `"stage"` | no |
| confident\_environment\_code | Short environment code used in service account and instance names, such as p. | `string` | `"s"` | no |
| confident\_eso\_service\_account\_name | Kubernetes ServiceAccount the External Secrets Operator store authenticates as. | `string` | `"external-secrets-sa"` | no |
| confident\_exports\_bucket | Name part of the exports bucket. A random suffix keeps the full name globally unique. | `string` | `"exports"` | no |
| confident\_exports\_bucket\_enabled | Create the bucket that holds generated exports (traces, conversations, audit logs). | `bool` | `true` | no |
| confident\_gcp\_region | Region for the regional cluster and the data plane. | `string` | `"us-central1"` | no |
| confident\_gke\_admin\_user | Optional user granted roles/container.admin. | `string` | `""` | no |
| confident\_gke\_deletion\_protection | Refuse to destroy the GKE cluster. Set false before an intentional teardown. | `bool` | `true` | no |
| confident\_ingestion\_bucket | Name part of the ingestion bucket. A random suffix keeps the full name globally unique. | `string` | `"ingestion"` | no |
| confident\_ingestion\_bucket\_enabled | Create the bucket the API stages incoming traces in before the ingestion worker stores them. | `bool` | `true` | no |
| confident\_ingestion\_bucket\_expiration\_days | Days after which objects left in the ingestion bucket are deleted. | `number` | `1` | no |
| confident\_kubernetes\_version | GKE version. | `string` | `"1.35"` | no |
| confident\_managed\_redis\_enabled | Create Memorystore for Redis in place of the in-cluster Redis. | `bool` | `false` | no |
| confident\_master\_ipv4\_cidr\_block | /28 range for the private GKE control plane. | `string` | `"172.16.0.0/28"` | no |
| confident\_node\_group\_desired\_size | Initial nodes per zone in the node pool. | `number` | `4` | no |
| confident\_node\_group\_max\_size | Maximum nodes per zone in the node pool. | `number` | `8` | no |
| confident\_node\_group\_min\_size | Minimum nodes per zone in the node pool. | `number` | `2` | no |
| confident\_node\_image\_type | Image type for the GKE nodes. | `string` | `"COS_CONTAINERD"` | no |
| confident\_node\_machine\_type | Machine type for the GKE nodes. | `string` | `"n2-standard-8"` | no |
| confident\_payloads\_bucket | Name part of the payloads bucket. | `string` | `"payloads"` | no |
| confident\_psql\_db\_name | Name of the application database. | `string` | `"confident_db"` | no |
| confident\_psql\_edition | Cloud SQL edition. ENTERPRISE pairs with db-custom-* tiers; ENTERPRISE\_PLUS needs db-perf-optimized-N-* tiers. | `string` | `"ENTERPRISE"` | no |
| confident\_psql\_instance\_class | Cloud SQL machine tier. | `string` | `"db-custom-2-7680"` | no |
| confident\_psql\_password | PostgreSQL password. Leave empty to auto-generate a random one. | `string` | `""` | no |
| confident\_psql\_username | Name of the application database user. | `string` | `"confident"` | no |
| confident\_psql\_version | Cloud SQL PostgreSQL version. | `string` | `"POSTGRES_17"` | no |
| confident\_public\_access\_cidrs | CIDRs allowed to reach the public GKE control plane when confident\_public\_gke=true. | `list(string)` | ```[ "0.0.0.0/0" ]``` | no |
| confident\_public\_gke | Expose the GKE control plane on a public endpoint, needed for kubectl and helm from outside the network. | `bool` | `false` | no |
| confident\_redis\_memory\_size\_gb | Memorystore size in GB. | `number` | `1` | no |
| confident\_redis\_tier | Memorystore tier: BASIC or STANDARD\_HA. | `string` | `"STANDARD_HA"` | no |
| confident\_redis\_version | Memorystore Redis version. | `string` | `"REDIS_7_2"` | no |
| confident\_region\_prefix | Prefix for the Cloud SQL instance and node pool names. | `string` | `"dgcp"` | no |
| confident\_secrets\_name | Name part of the Secret Manager secret. | `string` | `"confident"` | no |
| confident\_service\_account\_name | Kubernetes ServiceAccount the app runs as, bound to the app Google service account. | `string` | `"confident"` | no |
| confident\_service\_account\_namespace | Kubernetes namespace the chart is installed into, used for the Workload Identity bindings. | `string` | `"confident-ai"` | no |
| confident\_tags | Labels applied to the resources that support them. | `map(string)` | `{}` | no |
| confident\_test\_cases\_bucket | Name part of the test cases bucket. | `string` | `"testcases"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| app\_service\_account\_email | Set as Helm serviceAccount.annotations["iam.gke.io/gcp-service-account"]. |
| clickhouse\_backup\_bucket | Helm clickhouse.backup.gcs.bucket (null when disabled). |
| cluster\_name | GKE cluster name. |
| code\_executor\_function\_url | Helm codeExecutor.gcp.functionUrl / CODE\_EXECUTOR\_GCP\_FUNCTION\_URL (null when disabled). |
| configure\_kubectl | Command to point kubectl at the cluster. |
| database\_url | PostgreSQL connection string (Helm secrets.data.DATABASE\_URL). |
| eso\_service\_account\_email | GSA for the external-secrets-sa KSA (null unless secret manager created). |
| exports\_bucket | Helm storage.exportsBucket (null when disabled). |
| helm\_values | Helm values for everything this module provisions, as YAML. Holds no secrets: DATABASE\_URL comes from the sensitive database\_url output. |
| ingestion\_bucket | Helm storage.ingestionBucket (null when disabled). |
| payloads\_bucket | Helm storage.payloadsBucket. |
| redis\_url | Managed Redis URL (Helm redis.externalUrl; null unless confident\_managed\_redis\_enabled=true). |
| secret\_manager\_secret\_id | Helm externalSecrets.remoteKey (null unless confident\_create\_secret\_manager=true). |
| test\_cases\_bucket | Helm storage.testCasesBucket. |
<!-- END_TF_DOCS -->

## Notes

- **Workload Identity, not OIDC keys**: the app GSA binds to `<project>.svc.id.goog[<namespace>/<name>]`.
- **Signed GCS URLs**: the app GSA also gets `roles/iam.serviceAccountTokenCreator` on itself so it can sign object URLs via the IAM Credentials API (there is no local key under Workload Identity). Enable `iamcredentials.googleapis.com`, or signing 500s with `iam.serviceAccounts.signBlob denied`.
- **Cloud SQL private IP** needs Private Services Access on the network; the module creates it (`confident_create_private_service_connection`, default `true`), set `false` if the network already has a PSA range.
- **Code executor** is a **Cloud Run** service running the `confident-code-sandbox-gcp` image mirrored into the Artifact Registry repo named by `confident_ar_repository_name`. It requires authentication and grants the app service account `roles/run.invoker`. Set `confident_code_executor_enabled = false` to skip it.
- **Ingestion bucket**: objects older than `confident_ingestion_bucket_expiration_days` are deleted, and so are older versions after the same number of days.
- The database password is generated and exposed only through the sensitive `database_url` output.
