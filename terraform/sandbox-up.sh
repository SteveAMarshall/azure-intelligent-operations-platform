#!/usr/bin/env bash
# One-command fresh lab build for Azure Cloud Shell (Bash).
# Run after: sandbox started, portal signed in, az login --use-device-code.
# Replaces the two manual "type yes" reviews with automatic plan checks.
set -euo pipefail
umask 077
cd "$(dirname "$0")"

with_aks=yes
if [[ "${1:-}" == "--no-aks" ]]; then with_aks=no; fi

source ./check-plan.sh
source ./sandbox.sh            # selects and exports subscription + group, or exits

echo "== 1/6 Confirm the sandbox is empty"
existing=$(az resource list -g "$group" --query "[?type=='Microsoft.Network/virtualNetworks' || type=='Microsoft.Network/networkSecurityGroups' || starts_with(name, 'staiopstf')].name" -o tsv)
[[ -z "$existing" && ! -s ../bootstrap/terraform.tfstate && ! -f backend.tf && ! -s .terraform/terraform.tfstate ]] \
  || { echo "STOP: existing deployment or state. See runbooks/shared-state.md."; exit 1; }
[[ -e deployment.json ]] || cp profiles/standard.json deployment.json
source ./profile.sh
bash shared-state.sh inspect   # confirms the Blob login works before creating anything

echo "== 2/6 Create state storage (expect exactly 2 creates)"
(
  cd ../bootstrap
  terraform init -input=false -lockfile=readonly
  terraform fmt -check -recursive
  terraform validate
  terraform test
  terraform plan -input=false -lock-timeout=30s -out=bootstrap.tfplan
  check_plan bootstrap.tfplan create 2
  terraform apply -lock-timeout=30s bootstrap.tfplan
  rm -f bootstrap.tfplan
)

echo "== 3/6 Connect the network to remote state and save its plan"
bash shared-state.sh fresh
bash plan.sh

echo "== 4/6 Build the network (expect exactly 23 creates)"
check_plan lab.tfplan create 23
terraform apply -lock-timeout=30s lab.tfplan

echo "== 5/6 Verify"
bash shared-state.sh verify

echo "== 6/6 AKS cluster"
if [[ "$with_aks" == yes ]]; then
  bash aks-up.sh
else
  echo "Skipped (--no-aks)."
fi
echo "DONE: lab built and verified."
