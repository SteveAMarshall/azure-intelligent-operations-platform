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

Expect 25 passing tests. Six cover placement, nine cover subscription intake and ten cover access checks.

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

The Mac walkthrough at commit `1f29920` confirmed both paths and the rejection of an explicit Online request with corporate connectivity. These are local Terraform decisions only.

## Test an invalid request

~~~bash
terraform plan -var='corporate_connectivity=true' -var='requested_group=online'
~~~

Expect a failed output precondition. The request conflicts with our placement rule. Record the destination and required routes for network review. Stop after planning. No apply is needed.

The exercise does not enforce Azure Policy, create routes, assign roles or move subscriptions. Before proposing a real move, compare inherited permissions and policies at both scopes and follow the [subscription onboarding checklist](../runbooks/subscription-onboarding.md).

[Microsoft management group design guidance](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups)

## Review one subscription request

Run this from the governance folder using the [synthetic partner request](transfer.tfvars.example).

~~~bash
terraform plan -var-file=transfer.tfvars.example
~~~

The original placement output lists both candidate subscriptions. The [request checks](request.tf) select one stage and produce a separate review record. Look for `sub-transfer-nonprod`, Online, CC-1001, a proposed USD 250 monthly budget, three distinct principals and **Pending human review**. The amount is illustrative. No budget or access assignments are created.

| Check | Why it matters |
| --- | --- |
| Owner, on-call route, business unit and destination are present | Reviewers can trace responsibility for the service and its delivery path. |
| Stage is prod or nonprod, cost center uses CC-#### and budget is positive | Finance gets consistent input for one environment. |
| Data classification and scope are declared | Lab scope must stand alone and use synthetic nonproduction data. Other scopes are review labels. |
| Operator, auditor and deployment names differ after trimming and lowercasing | Catch obvious conflicts before identity review. Group membership is still unverified. |
| Requested parent agrees with the corporate route decision | Stop contradictory requests before handover. |

With restricted data, the reviewer list includes Privacy. Production adds the production change owner. Terraform does not collect approvals. Follow the [onboarding checklist](../runbooks/subscription-onboarding.md) to confirm the real identities, billing, data flows, applicable controls and sign-off.

To test a rejection, copy the example to a temporary file and change only the stage to prod.

~~~bash
trial=$(mktemp) &&
sed 's/"nonprod"/"prod"/' transfer.tfvars.example > "$trial" &&
terraform plan -var-file="$trial"
~~~

Expect a validation failure because the request still declares lab scope. Keep real customer data, credentials and identifiers out of the example. Omit the request entirely to run only the original placement exercise.

## Test environment isolation

Review the [permission matrix](../architecture/identity-and-access.md). The original Mac test rejected a production request carrying lab scope. Use the [production example](production.tfvars.example) to test access independently of that rule. All example names and amounts are synthetic.

~~~bash
terraform plan -var-file=production.tfvars.example
~~~

Expect `sub-transfer-prod`, three production principals, a production change owner and Privacy among the reviewers, and **Pending human review**. The proposed role boundaries describe what a reviewer must check.

Now replace only the deployer in a temporary copy.

~~~bash
trial=$(mktemp) &&
sed 's/transfer-prod-deployer/transfer-nonprod-deployer/' production.tfvars.example > "$trial" &&
terraform plan -var-file="$trial"
~~~

Expect a failed output precondition stating that deployment requires `transfer-prod-deployer`. The request keeps valid compliance inputs. The original file stays unchanged. Run `terraform test -filter=tests/access.tftest.hcl` for the ten focused tests. No apply is needed.

Local copies using `transfer-evidence-readers` must select the correct stage-specific name. The updated [nonproduction example](transfer.tfvars.example) uses `transfer-nonprod-evidence-readers`. Passing confirms name consistency only. No tenant access is required or verified.

## Recorded Mac walkthrough

At commit `b4e362d`, formatting and validation succeeded. The Mac ran all 15 tests successfully, including the production rejection for lab scope. The partner example proposed `sub-transfer-nonprod` under Online, with synthetic data, a USD 250 monthly budget request and five reviewers. The status remained **Pending human review**. The plan generated outputs only. No Azure resources, budget, approvals or role assignments were created.

## Production example review

On the Mac at `957c239`, formatting and validation succeeded and all 25 tests passed. The output-only plan proposed `sub-transfer-prod` under Online. The three declared principal names matched the production naming contract. Production added the change owner and restricted data added Privacy, bringing the proposed reviewer list to seven.

**Decision — pending human review.** The example describes restricted files going to an external delivery partner and lists only internal compliance scope. The rules allow that combination. Before approval, reviewers should document the data type, authorized recipient, applicable contractual and regulatory requirements, delivery controls and retention. Confirm the on-call route and budget with their owners. Verify the actual identities, memberships and effective permissions using the [permission matrix](../architecture/identity-and-access.md). No tenant checks, approvals or Azure changes occurred in this exercise.
