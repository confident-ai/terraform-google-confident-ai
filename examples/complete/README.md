# Complete

A production-shaped Confident AI install on Google Cloud with every optional piece turned on:

- GKE with a public control plane limited to `confident_public_access_cidrs`, and deletion protection.
- Cloud SQL for PostgreSQL with a larger tier, 14 days of backups and deletion protection.
- GCS buckets for test cases, payloads, exports, ingestion (objects expire after a day) and ClickHouse backups.
- The Cloud Run code executor, pulling the sandbox image from your Artifact Registry repository.
- A Secret Manager secret that the External Secrets Operator reads through Workload Identity.
- Memorystore for Redis (`STANDARD_HA`, `noeviction`) in place of the in-cluster Redis.

## Before you start

- An existing VPC network with a subnet that has two secondary ranges (pods and services) and Cloud NAT.
- The `container`, `sqladmin`, `servicenetworking`, `compute`, `iamcredentials`, `run`, `secretmanager`, `redis` and `artifactregistry` APIs enabled.
- The code sandbox image mirrored into the Artifact Registry repository you pass as `confident_ar_repository_name`.
- The External Secrets Operator installed in the cluster after it is created.

## Run it

```bash
cat > confident.auto.tfvars <<'TFVARS'
confident_gcp_project_id      = "my-gcp-project"
confident_network_name        = "confident-vpc"
confident_subnetwork_name     = "confident-subnet"
confident_ip_range_pods       = "confident-pods"
confident_ip_range_services   = "confident-services"
confident_ar_repository_name  = "confident"
confident_public_access_cidrs = ["203.0.113.0/24"]
TFVARS

terraform init
terraform apply
```

## Install the chart

1. Point `kubectl` at the cluster: `eval "$(terraform output -raw configure_kubectl)"`.
2. Store the app secrets in Secret Manager as one JSON object, adding your license key and the other secrets the chart documents. The chart turns each property into a key of the app Secret:

   ```bash
   jq -n --arg db "$(terraform output -raw database_url)" \
     '{DATABASE_URL: $db, BETTER_AUTH_SECRET: "…", GCS_HMAC_KEY: "…", GCS_HMAC_SECRET: "…"}' |
     gcloud secrets versions add "$(terraform output -raw secret_manager_secret_id)" --data-file=-
   ```

   `GCS_HMAC_KEY` and `GCS_HMAC_SECRET` are an HMAC key for a service account that can write to the ClickHouse backup bucket; the nightly backup job needs them.
3. Let the External Secrets Operator act as its Google service account:

   ```bash
   kubectl create namespace confident-ai
   kubectl create serviceaccount external-secrets-sa -n confident-ai
   kubectl annotate serviceaccount external-secrets-sa -n confident-ai \
     iam.gke.io/gcp-service-account="$(terraform output -raw eso_service_account_email)"
   ```

4. Install the chart with the generated values and your own:

   ```bash
   terraform output -raw helm_values > confident-infra.yaml
   helm upgrade --install confident-ai <confident-ai-chart> \
     --namespace confident-ai \
     -f confident-infra.yaml \
     -f my-values.yaml
   ```

The chart location and a full values walkthrough are in [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/gcp).

## Tear it down

Set `confident_gke_deletion_protection = false` and `confident_cloudsql_deletion_protection = false`, apply, then run `terraform destroy`. Empty the buckets first: GCS refuses to delete a bucket that still holds objects.
