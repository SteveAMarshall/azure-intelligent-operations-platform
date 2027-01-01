#!/usr/bin/env bash
# Create the AKS training cluster, connect kubectl, and create the lab namespace.
# Run after sandbox-up.sh. Settings match what the Pluralsight sandbox policy allows:
# Standard_D2s_v3, 1 node, no availability zones, Free tier.
set -euo pipefail
umask 077
cd "$(dirname "$0")"

[[ -f deployment.json ]] || { echo "STOP: no deployment.json. Run sandbox-up.sh first."; exit 1; }
source ./sandbox.sh      # selects and exports subscription + group, or exits
source ./profile.sh      # sets $app and $suffix, e.g. aiops and dev-eus-001

cluster="aks-$app-$suffix"
namespace=reliability-lab

echo "== 1/4 Confirm no cluster exists yet"
existing=$(az aks list -g "$group" --query "[].name" -o tsv)
[[ -z "$existing" ]] || { echo "STOP: cluster already exists: $existing"; exit 1; }

echo "== 2/4 Create $cluster (about 5-10 minutes)"
az aks create -g "$group" -n "$cluster" --location eastus \
  --tier free --kubernetes-version 1.36 \
  --node-count 1 --node-vm-size Standard_D2s_v3 \
  --network-plugin azure --network-plugin-mode overlay \
  --enable-managed-identity --enable-oidc-issuer --enable-workload-identity \
  --ssh-access disabled --output none

echo "== 3/4 Connect kubectl and wait for the node"
unset KUBECONFIG
mkdir -p "$HOME/.kube"
az aks get-credentials -g "$group" -n "$cluster" --overwrite-existing
kubectl config use-context "$cluster"
kubectl wait --for=condition=Ready nodes --all --timeout=300s

echo "== 4/4 Create the lab namespace"
kubectl create namespace "$namespace" --dry-run=client -o yaml | kubectl apply -f -
kubectl config set-context --current --namespace="$namespace"
kubectl get nodes
echo "DONE: $cluster is ready. kubectl uses the default ~/.kube/config, no export needed."
echo "If your shell still has an old KUBECONFIG set, run: unset KUBECONFIG"
