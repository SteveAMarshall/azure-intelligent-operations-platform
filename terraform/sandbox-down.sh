#!/usr/bin/env bash
# One-command lab teardown for Azure Cloud Shell (Bash).
# Deletes every AKS cluster in the sandbox group, then the Terraform network.
# Leaves the state storage account; it expires with the sandbox.
set -euo pipefail
umask 077
cd "$(dirname "$0")"

source ./check-plan.sh
source ./sandbox.sh            # selects and exports subscription + group, or exits

echo "== 1/4 Delete AKS clusters"
clusters=$(az aks list -g "$group" --query "[].name" -o tsv)
for c in $clusters; do
  echo "Deleting $c (about 5-10 minutes)"
  az aks delete -g "$group" -n "$c" --yes
done
[[ -z "$(az aks list -g "$group" --query "[].name" -o tsv)" ]] \
  || { echo "STOP: a cluster still exists. Check the portal."; exit 1; }
echo "No AKS clusters left."

echo "== 2/4 Plan the network deletion (expect exactly 23 deletes)"
terraform plan -destroy -input=false -lock-timeout=30s -out=cleanup.tfplan
check_plan cleanup.tfplan delete 23

echo "== 3/4 Delete the network"
terraform apply -lock-timeout=30s cleanup.tfplan
rm -f cleanup.tfplan

echo "== 4/4 Verify"
left=$(az resource list -g "$group" --query "[?!starts_with(name, 'staiopstf')].name" -o tsv)
[[ -z "$left" ]] || { echo "CHECK: still in the group: $left"; exit 1; }
echo "DONE: only the state storage account remains. End the sandbox in Pluralsight when finished."