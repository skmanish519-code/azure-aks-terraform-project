#!/usr/bin/env bash
# One-time: create the storage account that holds Terraform state.
#
# State locking: the azurerm backend takes a blob lease on the state file,
# so two runs can never write the same state at once.
# Access is Entra ID only (shared keys off); the pipeline identity gets
# "Storage Blob Data Contributor" from scripts/setup-oidc.sh.
#
# Usage:
#   az login
#   LOCATION=centralindia ./scripts/bootstrap-state.sh
set -euo pipefail

LOCATION="${LOCATION:-centralindia}"
RG="${TFSTATE_RESOURCE_GROUP:-rg-tfstate-landing-zone}"
SA="${TFSTATE_STORAGE_ACCOUNT:-sttfstate$(openssl rand -hex 3)}"
CONTAINER="${TFSTATE_CONTAINER:-tfstate}"
ME="$(az ad signed-in-user show --query id -o tsv)"

echo "Creating $RG / $SA / $CONTAINER in $LOCATION"
az group create -n "$RG" -l "$LOCATION" --tags managed_by=bootstrap purpose=terraform-state -o none

az storage account create -n "$SA" -g "$RG" -l "$LOCATION" \
  --sku Standard_ZRS --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --allow-shared-key-access false \
  --https-only true -o none

SA_ID="$(az storage account show -n "$SA" -g "$RG" --query id -o tsv)"

# Versioning + soft delete so a bad apply can be rolled back.
az storage account blob-service-properties update --account-name "$SA" -g "$RG" \
  --enable-versioning true \
  --enable-delete-retention true --delete-retention-days 30 \
  --enable-container-delete-retention true --container-delete-retention-days 30 -o none

# Let the person running this read/write state locally too.
az role assignment create --assignee-object-id "$ME" --assignee-principal-type User \
  --role "Storage Blob Data Contributor" --scope "$SA_ID" -o none

# Role assignments can take a minute to apply to the data plane.
for i in {1..12}; do
  if az storage container create -n "$CONTAINER" --account-name "$SA" --auth-mode login -o none 2>/dev/null; then
    break
  fi
  echo "waiting for RBAC to apply ($i/12)..."; sleep 10
done

az lock create -n do-not-delete-state -g "$RG" --lock-type CanNotDelete -o none

cat <<OUT

Done. Use these values:
  TFSTATE_RESOURCE_GROUP=$RG
  TFSTATE_STORAGE_ACCOUNT=$SA
  TFSTATE_CONTAINER=$CONTAINER

Local runs: copy terraform/environments/<env>/backend.hcl.example to backend.hcl,
fill in the values above and run: terraform init -backend-config=backend.hcl
OUT
