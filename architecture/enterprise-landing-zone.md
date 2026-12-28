# Enterprise Azure landing zone for SaaS products

**Proposed architecture · December 27, 2026**

[Subscription onboarding](../runbooks/subscription-onboarding.md) · [Network lab](network-design.md) · [Deployment evidence](../README.md)

A landing zone gives a product team an Azure environment with agreed access, network paths, policies, monitoring and cost ownership. The platform team maintains shared services. Each product team owns its workloads and the customer outcomes those workloads support.

## What the lab demonstrates

| Capability | Evidence | Remaining work |
| --- | --- | --- |
| Storage and network provisioning | Terraform created two storage objects and 23 network objects in a replacement sandbox. The follow-up network plan found no differences. | Repeat the patched workflow uninterrupted. Test state recovery and concurrent writers. |
| Workload isolation | One VNet, five subnets, four NSG associations and eight custom rules. The AKS subnet is reserved and empty. | Test actual traffic and allocate nonoverlapping addresses before connecting any networks. |
| Identity and state | Interactive training identity and Azure Blob network state. Bootstrap state remains local. | Establish permanent deployment identities, access reviews, protected bootstrap state and a recovery owner. |
| Governance | Ten [lab tags](../terraform/tags.json), Terraform tests and manual review. | Test inherited policy, exceptions, access boundaries, alert delivery and independent audit evidence. |

The training provider owns the tenant and subscription. The sandbox is a stand-in for a disposable environment. Its resource group does not establish an enterprise management group hierarchy. Pluralsight restricts role definitions and assignments. Keep the lab subscription checks intact.

## Proposed hierarchy

Assume a single organization with an existing Microsoft Entra tenant and multiple SaaS products. Use the existing tenant unless a separate trust boundary is justified. Each subscription has one parent management group. The diagram shows governance inheritance. Network routing is a separate decision.

~~~mermaid
flowchart TD
    R["Tenant root"] --> E["Enterprise"]
    E --> P["Platform"]
    E --> W["Workloads"]
    E --> S["Sandbox"]
    E --> D["Decommissioned"]
    W --> C["Corp"]
    W --> O["Online"]
    C --> CN["Integration nonproduction subscription"]
    C --> CP["Integration production subscription"]
    O --> ON["Transfer nonproduction subscription"]
    O --> OP["Transfer production subscription"]
    S --> L["Disposable lab subscription"]
~~~

The upper boxes are management groups. Named subscriptions are examples. The platform subscriptions are listed below. Keep tenant root assignments minimal. Apply shared controls under Enterprise and narrower controls where workload requirements differ. Keep product-specific access at subscription or resource group scope.

| Placement | Decision rule | Owner |
| --- | --- | --- |
| Platform | Shared services with a lifecycle independent of product releases | Cloud platform |
| Corp | Workload needs private connectivity to corporate networks through a hub | Product team with networking review |
| Online | Workload can operate without corporate routes, including internet-facing SaaS | Product team with security review |
| Sandbox | Synthetic data, expiry, cost limit and no production connectivity | Lab sponsor |
| Decommissioned | Retired subscription undergoing evidence retention and closure | Platform and records owners |

Use separate production and nonproduction subscriptions under the same applicable workload group. This separates deployment permissions, costs and quotas while keeping common policies together. A public endpoint alone does not determine placement. If the transfer service needs a corporate destination, reassess its routes and placement before provisioning.

## Shared services

Create dedicated subscriptions as operating responsibilities warrant. Separate shared services from product deployments so a product teardown cannot remove the logging, routing or recovery services needed to investigate it.

| Proposed subscription | Accountable team | First acceptance test |
| --- | --- | --- |
| Connectivity | Network engineering | Validate private DNS and approved hub routes. Verify an unauthorized spoke cannot reach a peer. |
| Management | Cloud operations | Deliver an activity event to central storage and route a test alert to the correct on-call team. |
| Security | Security operations | Demonstrate independent access to incident evidence and a denied deletion by a workload operator. |
| Identity, if needed | Identity engineering | Verify recovery of any hosted directory or identity infrastructure. Microsoft Entra ID itself is tenant-wide. |

For a small initial deployment, document the reason for each subscription before creating it. Use separate state and deployment identities for platform services and each workload environment. A distinct blob key organizes state. Use separately authorized containers or accounts where access must be isolated. Restrict the state writer to its assigned container and test access from the intended deployment runner.

## Managed file transfer example

Propose two Online subscriptions for a service that accepts files from customers and delivers them to external partners without corporate routing. Start with nonproduction and synthetic files. The proposed flow is separate from the existing empty network.

~~~mermaid
flowchart LR
    U["Customer"] --> G["Approved ingress"]
    G --> A["Transfer API"]
    A --> Q["Delivery queue"]
    Q --> W["Worker"]
    W --> T["Partner destination"]
    A -.-> M["Service telemetry"]
    Q -.-> M
    W -.-> M
    T -.-> V["Delivery check"]
    V -.-> M
~~~

The product owner defines the delivery deadline and success target. Measure eligible transfers confirmed at the destination by their deadline divided by all eligible transfers due in the measurement window. Record the reporting window, exclusions and treatment of retries before setting an alert threshold. Use opaque transfer IDs and exclude customer payloads from telemetry.

Test a stalled worker while uploads still succeed. Watch the age of the oldest pending transfer and verify that an alert reaches the on-call team before a deadline is missed. Following recovery, verify the destination received the synthetic file exactly once and the backlog drained. Escalate ambiguous delivery status to a human before replay. A clean Terraform plan alone cannot establish recovery.

## Implementation order

1. Confirm tenant, billing responsibility, ownership and workload placement with the [onboarding checklist](../runbooks/subscription-onboarding.md).
2. Review the management group hierarchy, inherited controls and Entra group assignments in an authorized test environment. Separate the authority to grant roles from routine deployment access.
3. Establish protected state storage, central diagnostics, approved network connectivity and cost alerts. Test failure and recovery before delegating access.
4. Pilot one nonproduction subscription. Evaluate policy in audit mode, investigate findings and test denial on disposable resources before broader enforcement.
5. Require a separate production review with access, restore and customer delivery evidence. Record exception owners and expiration dates.

## References

- [Microsoft Azure landing zone architecture](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/)
- [Management group design recommendations](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups)
- [Subscription vending guidance](https://learn.microsoft.com/en-us/azure/architecture/landing-zones/subscription-vending)
- [AzureRM backend and identity scopes](https://developer.hashicorp.com/terraform/language/backend/azurerm)
- [Pluralsight Azure sandbox restrictions](https://help.pluralsight.com/hc/en-us/articles/24392988447636-Azure-cloud-sandbox)
