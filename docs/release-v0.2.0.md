# v0.2.0 · Reproducible Azure sandbox

Build a development network in a fresh Pluralsight Azure sandbox using Cloud Shell and Terraform. Start with the [browser runbook](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/blob/v0.2.0/runbooks/new-environment.md).

- Bootstrap a storage account and private container. Local bootstrap state tracks these two resources. Azure Blob Storage holds the network state.
- Deploy 23 network objects including five subnets, five security groups and eight inbound rules. The reserved AKS subnet has no attached security group and should remain empty.
- Use the standard 001 profile for new labs. Existing 002 deployments keep their original network name and state key.
- Preview subscription placement, ownership, cost and access proposals. These exercises do not provision subscriptions or grant permissions.
- Run automated checks for remediation, backend handling, deployment profiles, governance, storage and networking without Azure credentials.

## Validation and limits

On December 28, 2026 the operator reported a fresh Cloud Shell deployment through verification with no extra commands and no network changes on the final plan. This exercise does not test application availability or production compliance. Sandbox expiry can remove both the network and its backend. Protect bootstrap state outside the repository.

Use the original CLI remediation exercise only with its designated test subnet. Do not point it at the Terraform network.
