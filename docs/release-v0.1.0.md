# v0.1.0 · Azure subnet remediation lab

First release for Steve Marshall’s Azure Intelligent Operations Platform.

## Evidence

On December 27, 2026, Steve ran the repair function in an Azure training sandbox. A dedicated test subnet started without an NSG. The first invocation reported a verified association in 7 seconds. The second reported that the subnet was already compliant. The initial condition was deliberately created, with no production incident or customer outage.

The exported script passed Bash syntax validation. Seven offline scenarios exercised the standalone file using simulated Azure CLI responses. See [test output](offline-results.txt). The exported file has not been rerun against live Azure as part of this review.

## Operational boundaries

- The script looks up an NSG by name in the current subscription. It does not pin a subscription ID or validate the NSG rules.
- The read and subsequent update are separate operations. A concurrent change could be overwritten. Use an isolated lab with one writer.
- Verification checks the association, not packet flow. Escalation is terminal output and a failure exit code. No incident is opened.
- Before scheduling the script, add an explicit subscription check, a read-only mode, and durable event logging. Test with isolated workloads before drawing conclusions about connectivity.
