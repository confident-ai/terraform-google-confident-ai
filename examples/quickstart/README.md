# Quickstart

The smallest Confident AI install on Google Cloud: a regional GKE cluster with a public control plane, Cloud SQL for PostgreSQL, and the GCS buckets the app needs. The code executor, Secret Manager and Memorystore stay off; Redis and ClickHouse run in the cluster through the Helm chart.

## Before you start

- An existing VPC network with a subnet that has two secondary ranges (pods and services) and Cloud NAT.
- The `container`, `sqladmin`, `servicenetworking`, `compute` and `iamcredentials` APIs enabled.
- `gcloud auth application-default login`.

## Run it

```bash
terraform init
terraform apply \
  -var confident_gcp_project_id=my-gcp-project \
  -var confident_network_name=confident-vpc \
  -var confident_subnetwork_name=confident-subnet \
  -var confident_ip_range_pods=confident-pods \
  -var confident_ip_range_services=confident-services
```

The control plane accepts connections from anywhere so that `kubectl` and `helm` work from your machine. Set `confident_public_access_cidrs` on the module to narrow it, as the [complete example](../complete) does.

## Install the chart

```bash
eval "$(terraform output -raw configure_kubectl)"
terraform output -raw helm_values > confident-infra.yaml

helm upgrade --install confident-ai <confident-ai-chart> \
  --namespace confident-ai --create-namespace \
  -f confident-infra.yaml \
  -f my-values.yaml \
  --set-string secrets.data.DATABASE_URL="$(terraform output -raw database_url)"
```

`my-values.yaml` holds what Terraform does not know: your URLs, ingress, license key and the remaining secrets. The chart location and a full values walkthrough are in [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/gcp).

## Tear it down

The GKE cluster and the Cloud SQL instance are protected from deletion. Set `confident_gke_deletion_protection = false` and `confident_cloudsql_deletion_protection = false` on the module, apply, then run `terraform destroy`.
