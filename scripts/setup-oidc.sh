#!/usr/bin/env bash
# One-time: create the Entra app registration that GitHub Actions and
# Azure DevOps sign in as, with federated credentials (OIDC) instead of a
# client secret, and grant it the rights the landing zone needs.
#
# Usage:
#   az login   # as someone who can create app registrations and assign roles
#   GITHUB_REPO=<owner>/<repo> \
#   TFSTATE_RESOURCE_GROUP=... TFSTATE_STORAGE_ACCOUNT=... \
#   ./scripts/setup-oidc.sh
#
# Optional:
#   Azure DevOps: create the service connections sc-landing-zone-dev and
#   sc-landing-zone-prod as "Azure Resource Manager > Workload identity
#   federation (manual)", then copy the Issuer and the Subject identifier the
#   page shows into:
#     ADO_ISSUER=...  ADO_SUBJECT_DEV=...  ADO_SUBJECT_PROD=...
set -euo pipefail

: "${GITHUB_REPO:?set GITHUB_REPO=<owner>/<repo>}"
: "${TFSTATE_RESOURCE_GROUP:?run scripts/bootstrap-state.sh first}"
: "${TFSTATE_STORAGE_ACCOUNT:?run scripts/bootstrap-state.sh first}"
APP_NAME="${APP_NAME:-sp-landing-zone-pipelines}"

SUB_ID="$(az account show --query id -o tsv)"
TENANT_ID="$(az account show --query tenantId -o tsv)"

APP_ID="$(az ad app list --display-name "$APP_NAME" --query '[0].appId' -o tsv)"
if [[ -z "$APP_ID" ]]; then
  APP_ID="$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)"
  az ad sp create --id "$APP_ID" -o none
fi
SP_ID="$(az ad sp show --id "$APP_ID" --query id -o tsv)"
echo "App $APP_NAME: appId=$APP_ID spObjectId=$SP_ID"

add_cred() { # name subject [issuer]
  local issuer="${3:-https://token.actions.githubusercontent.com}"
  if az ad app federated-credential list --id "$APP_ID" --query "[?name=='$1']" -o tsv | grep -q .; then
    echo "  federated credential $1 exists"; return
  fi
  az ad app federated-credential create --id "$APP_ID" -o none --parameters "{
    \"name\": \"$1\", \"issuer\": \"$issuer\", \"subject\": \"$2\",
    \"audiences\": [\"api://AzureADTokenExchange\"]}"
  echo "  added federated credential $1 -> $2"
}

# GitHub: PR plans, main-branch plans, and the two approval environments.
add_cred gh-pull-request "repo:${GITHUB_REPO}:pull_request"
add_cred gh-main         "repo:${GITHUB_REPO}:ref:refs/heads/main"
add_cred gh-env-dev      "repo:${GITHUB_REPO}:environment:dev"
add_cred gh-env-prod     "repo:${GITHUB_REPO}:environment:prod"

# Azure DevOps service connections (workload identity federation, manual).
if [[ -n "${ADO_ISSUER:-}" ]]; then
  [[ -n "${ADO_SUBJECT_DEV:-}" ]] && add_cred ado-dev "$ADO_SUBJECT_DEV" "$ADO_ISSUER"
  [[ -n "${ADO_SUBJECT_PROD:-}" ]] && add_cred ado-prod "$ADO_SUBJECT_PROD" "$ADO_ISSUER"
  echo "  then finish each service connection with client ID $APP_ID and tenant $TENANT_ID"
fi

# Azure RBAC. Owner is needed because Terraform creates role assignments;
# a tighter option is Contributor + Role Based Access Control Administrator
# with a condition on the roles it may assign.
az role assignment create --assignee-object-id "$SP_ID" --assignee-principal-type ServicePrincipal \
  --role Owner --scope "/subscriptions/$SUB_ID" -o none
# Management groups and policy at the tenant root group.
az role assignment create --assignee-object-id "$SP_ID" --assignee-principal-type ServicePrincipal \
  --role "Management Group Contributor" --scope "/providers/Microsoft.Management/managementGroups/$TENANT_ID" -o none
az role assignment create --assignee-object-id "$SP_ID" --assignee-principal-type ServicePrincipal \
  --role "Resource Policy Contributor" --scope "/providers/Microsoft.Management/managementGroups/$TENANT_ID" -o none
# State storage (data plane, Entra auth).
SA_ID="$(az storage account show -n "$TFSTATE_STORAGE_ACCOUNT" -g "$TFSTATE_RESOURCE_GROUP" --query id -o tsv)"
az role assignment create --assignee-object-id "$SP_ID" --assignee-principal-type ServicePrincipal \
  --role "Storage Blob Data Contributor" --scope "$SA_ID" -o none

# Microsoft Graph application permission so Terraform can create the
# Entra admin group (Group.Create). Needs admin consent.
GRAPH=00000003-0000-0000-c000-000000000000
GROUP_CREATE=bf7b1a76-6e77-406b-b258-bf5c7720e98f
az ad app permission add --id "$APP_ID" --api "$GRAPH" --api-permissions "${GROUP_CREATE}=Role" -o none 2>/dev/null || true
echo "Grant admin consent (Global Admin / Privileged Role Admin):"
echo "  az ad app permission admin-consent --id $APP_ID"

cat <<OUT

GitHub > Settings > Secrets and variables > Actions > Variables:
  AZURE_CLIENT_ID=$APP_ID
  AZURE_TENANT_ID=$TENANT_ID
  AZURE_SUBSCRIPTION_ID=$SUB_ID
  TFSTATE_RESOURCE_GROUP=$TFSTATE_RESOURCE_GROUP
  TFSTATE_STORAGE_ACCOUNT=$TFSTATE_STORAGE_ACCOUNT
  TFSTATE_CONTAINER=${TFSTATE_CONTAINER:-tfstate}
  TF_UNIQUE_SUFFIX=<5 lowercase letters/digits>
  JUMPBOX_SSH_PUBLIC_KEY=<contents of your .pub file>
  ADMIN_GROUP_MEMBER_OBJECT_IDS=["<your user object id>","$SP_ID"]
GitHub > Settings > Environments: create "dev" and "prod" with required reviewers.
OUT
