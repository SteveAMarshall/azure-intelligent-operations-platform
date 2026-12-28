# Lab 02 · Azure networking with Terraform

**[Open the complete beginner runbook](../runbooks/new-environment.md)** for sandbox access, tools, setup, plan review, deployment, troubleshooting and cleanup. Start in a browser. No software installation is required on your computer.

| File | Purpose |
| --- | --- |
| [settings](settings/main.tf) | [Deployment profiles](../runbooks/deployment-profiles.md) for existing 002 and fresh 001 worktrees |
| [start-sandbox.sh](start-sandbox.sh) | Start with [storage](../bootstrap/main.tf), initialize shared state and preview the network |
| [shared-state.sh](shared-state.sh) | [Migrate, connect or verify](../runbooks/shared-state.md) |
| [main.tf](main.tf) | Existing group lookup, [ten tags](tags.json), subnet ranges, rules and associations |
| [versions.tf](versions.tf) | Terraform 1.7 to below 2.0 and AzureRM 4.x |
| [.terraform.lock.hcl](.terraform.lock.hcl) | Selected provider version and checksums |
| [plan.sh](plan.sh) | Checks the sandbox and prepares a saved plan without applying it |
| [tests/network.tftest.hcl](tests/network.tftest.hcl) | Two mock tests covering the network and group validation |

A clean deployment creates 23 managed objects. In the recorded sandbox exercise, both mock tests passed, Terraform added 23 objects with no changes or deletions, and the next plan reported no changes. The original CLI network remained in place.

**State ownership.** The network uses shared Azure Blob state in the fresh sandbox walkthrough. The separate storage deployment keeps local state in the bootstrap directory. Keep that file private and backed up. The provider lock file is separate from Terraform state. Never run the Lab 01 remediation script on this network.

## Check the code on a Mac

For offline checks, use a fresh local clone of the `lab/terraform-network` branch. Open the repository folder in VS Code, then choose **Terminal → New Terminal**. From the repository root, run the block below. If your prompt already ends in `terraform`, skip the first line.

~~~bash
cd terraform
terraform init -lockfile=readonly &&
terraform fmt -check -recursive &&
terraform validate &&
terraform test
~~~

The first initialization needs internet access to download AzureRM. The two tests use a mock provider. They do not need an Azure login or the Azure CLI. Expect **2 passed, 0 failed**. For a live deployment use the shared state runbook. Run the same four Terraform checks in the sibling bootstrap directory to test storage. Run `terraform -chdir=settings test` for the 11 profile checks and `bash tests/shared-state.sh` from this directory to check the helper with simulated commands and jq.

### Troubleshoot a provider checksum mismatch

The lock file covers Linux Cloud Shell (`linux_amd64`), Intel Macs (`darwin_amd64`) and Apple Silicon (`darwin_arm64`). Check `terraform version` for your platform. If your checkout predates the fix, use `git status` and, with a clean working tree on the lab branch, `git pull --ff-only`. Repeat the checks above.

When intentionally maintaining the supported platforms, run these commands from the Terraform directory.

~~~bash
terraform providers lock -platform=linux_amd64 -platform=darwin_amd64 -platform=darwin_arm64 &&
git diff -- .terraform.lock.hcl
~~~

Verify the expected HashiCorp signer and provider version. Review any additions before committing. An up-to-date checkout should need no change. If a checksum still fails, stop and investigate the provider source and cache. Never remove the lock file or disable verification to suppress a mismatch.

[HashiCorp provider lock reference](https://developer.hashicorp.com/terraform/cli/commands/providers/lock)

[Network design](../architecture/network-design.md) · [Operating standards](../standards/operations.md)
