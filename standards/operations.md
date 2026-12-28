# Operating standards for the Azure network lab

[Start the lab](../runbooks/new-environment.md) · [Network inventory](../architecture/network-design.md) · [Configuration](../terraform/main.tf)

## Names and ownership

The examples below describe the original 002 deployment. See [deployment profiles](../runbooks/deployment-profiles.md) for fresh 001 defaults, role-based NSG names and tag overrides.

Use lowercase words separated by hyphens. The lab maintainer reviews proposed changes to names, tags and access rules. The owner and cost center below are training examples.

| Resource | Pattern | Example |
| --- | --- | --- |
| Resource group | Assigned by Pluralsight | Ends in `-playground-sandbox` |
| Virtual network | vnet-workload-environment-region-instance | `vnet-aiops-dev-eus-002` |
| Subnet | snet-purpose | `snet-application` |
| Network security group | nsg-purpose-environment-region-instance | `nsg-application-dev-eus-002` |

`aiops` identifies the project, `dev` is development, `eus` is East US and `002` distinguishes this deployment from the earlier CLI build. Subnet names can repeat across VNets. The CLI exercise used shorter names such as `mgmt` and `app`. Use the full Terraform names in the network inventory for this lab.

## Ten required tags

The network and [storage bootstrap](../bootstrap/main.tf) read [tags.json](../terraform/tags.json). Storage also preserves extra group tags, with standard values taking precedence. Terraform assigns these values directly to the VNet and all five NSGs. This configuration reads the resource group without changing its tags. It does not attach tags to subnets, rules or associations.

| Key | Terraform lab value | Decision it supports |
| --- | --- | --- |
| Environment | Development | Distinguish development from production |
| Application | IntelligentOps | Group the project's resources |
| Owner | CloudOperations | Identify the team responsible for follow-up |
| CostCenter | CC-1001 | Attribute lab spend |
| BusinessUnit | Engineering | Roll costs up to a business area |
| ManagedBy | Terraform | Identify where to change configuration |
| DataClassification | Internal | Record the example classification. Use synthetic data only. |
| Criticality | Low | Record the exercise's recovery priority |
| ComplianceScope | Lab | Identify training scope without claiming certification |
| AutoShutdown | Enabled | Mark eligibility for future scheduling. No shutdown job exists. |

The CLI exercise uses `ManagedBy=AzureCLI`. A tag count alone cannot detect an incorrect value. Compare the full map when reviewing a change. In the same Bash session as the runbook, run these read-only commands.

~~~bash
source ./profile.sh
az network vnet show -g "$TF_VAR_resource_group_name" -n "$expected_vnet" --query tags -o json
az network nsg list -g "$TF_VAR_resource_group_name" --query "[?ends_with(name, '-$suffix')].{Name:name,Tags:tags}" -o json
~~~

## Changes, exceptions and evidence

- Edit the Terraform source on a branch. Update the tests and documentation in the same change. Preserve the provider lock file. Review formatting, validation, mock tests and a sandbox plan before applying.
- For exceptions, record the affected resource, reason, owner, reviewer, expiry date and rollback steps. The review process is manual. Azure Policy and automatic remediation are not installed by this lab.
- Keep a sanitized record of the commit, environment, timestamp, test results, plan counts, apply summary and follow-up plan. Record failed steps and the response. Never commit secrets, local state, saved plans or a raw terminal transcript.
- For a failed change, compare Terraform state with Azure first. Revert the relevant code, generate a new plan and check for replacements. Reverting a Git commit alone does not change Azure.
- The current checks cover configuration. When workloads are introduced, define success criteria, collect metrics, logs and traces, and test both allowed and denied connections. Record customer impact and recovery evidence separately from infrastructure deployment times.

## Working outside the training sandbox

Review the [enterprise landing zone design](../architecture/enterprise-landing-zone.md) and [subscription onboarding checklist](../runbooks/subscription-onboarding.md) before provisioning a permanent environment.

The sandbox runbook assumes an existing subscription and resource group. It explicitly checks for a training subscription and group suffix. Keep those safeguards in place. A permanent deployment needs a separate configuration and review.

1. Obtain an approved subscription, billing owner, management group, region, budget and address allocation.
2. Establish role-based access and a deployment identity. Verify that Microsoft.Network is registered. This provider configuration disables automatic registration.
3. Create a separate resource group and protected remote state storage with restricted access, locking and recovery. Choose a distinct state key per environment before initializing.
4. Review naming, routing, policy, diagnostic logging, incident ownership and exceptions with the relevant teams. Replace the lab-only values and review the AKS exclusion.
5. Test in development, review the plan, approve changes and validate actual traffic before promotion.

[Azure subscription provisioning](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-area/subscription-vending) · [Terraform Azure backend](https://developer.hashicorp.com/terraform/language/backend/azurerm)
