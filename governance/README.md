# Lab 03 · Choose a management group for a SaaS workload

A management group lets an organization apply shared policies to subscriptions. A subscription gives a team a boundary for access, cost reporting and resource ownership. This exercise models [our proposed architecture](../architecture/enterprise-landing-zone.md) with Terraform outputs only. It requires no Azure login or provider and creates no cloud resources.

## Compare two destinations

Open a terminal at the repository root. Use Terraform 1.7 or later in the 1.x series. The commands below stay in the governance directory and use no network state.

~~~bash
cd governance &&
terraform init -backend=false &&
terraform fmt -check -recursive &&
terraform validate &&
terraform test
~~~

Expect six passing tests. Three check expected results and three confirm that conflicting requests are rejected.

A file-transfer service sends synthetic files to external partners. It has no route to the corporate network. Preview its proposed placement.

~~~bash
terraform plan
~~~

Now assume one destination is an internal corporate server. Predict which output changes, then run the second plan.

~~~bash
terraform plan -var='corporate_connectivity=true'
~~~

| Decision | Partner only | Corporate route required |
| --- | --- | --- |
| Parent group under Enterprise / Workloads | Online | Corp |
| Nonproduction subscription | sub-transfer-nonprod | sub-transfer-nonprod |
| Production subscription | sub-transfer-prod | sub-transfer-prod |

The parent changes because the network requirements change. Separate subscriptions allow distinct access and spending controls while inheriting the same group policy. This is one organization's design choice. A public endpoint alone cannot establish the routing requirements.

## Test an invalid request

~~~bash
terraform plan -var='corporate_connectivity=true' -var='requested_group=online'
~~~

Expect a failed output precondition. The request conflicts with our placement rule. Record the destination and required routes for network review. Stop after planning. No apply is needed.

The exercise does not enforce Azure Policy, create routes, assign roles or move subscriptions. Before proposing a real move, compare inherited permissions and policies at both scopes and follow the [subscription onboarding checklist](../runbooks/subscription-onboarding.md).

[Microsoft management group design guidance](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups)
