# Follow a GitHub Actions run from commit to release

**Where to work** — Open the [repository in your browser](https://github.com/SteveAMarshall/azure-intelligent-operations-platform). Leave Azure Cloud Shell closed for this exercise. No sandbox, local Terraform installation, Azure login or personal access token is needed.

## 1. Find the configuration

Choose **Code** and select the branch you want to inspect. Open [`.github/workflows/validate.yml`](../.github/workflows/validate.yml). GitHub reads this text file to decide when to run and what to execute. YAML indentation groups settings. Use spaces, and keep steps aligned under their job.

To set this up in a new copy of the project, first check **Settings → Actions → General** if you administer the repository. Actions must be enabled and the checkout and Terraform setup actions must be permitted. Keep the existing organization policy. Use **Code → Add file → Create new file**, enter `.github/workflows/validate.yml`, copy the reviewed configuration and commit on a new branch. Open a pull request targeting `main`. This workflow expects the lab folders and tests. For a first practice exercise, copy only the validation job and omit the release job. In this repository the workflow already exists. Do not create a duplicate.

## 2. Watch one run

1. Click [Actions](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/actions/workflows/validate.yml) and choose **Validate Azure lab**.
2. Open a run. Check the branch, event and commit before interpreting a green check. A push and a pull request can produce different runs for the same change.
3. Click **validate** under Jobs. Expand the shell checks and then the Terraform step. Search for `Testing governance`, `Testing terraform/settings`, `Testing bootstrap` and `Testing terraform`. Each folder reports its own test count.
4. Check **release**. A skipped job is expected for pull requests and manual runs. A successful validation by itself does not prove publication.

Once the file is on the default branch, a user with write access can choose **Run workflow**, select `main` and click **Run workflow** again. This is a safe practice run. It runs validation even if the previous run passed. It does not publish a release.

## 3. Read the triggers and jobs

| YAML item | What it controls here |
| --- | --- |
| `name` | The title in the Actions sidebar. |
| `on.pull_request.branches` | Check a proposed change targeting main when the PR opens, reopens or receives commits. |
| `on.push.branches` | Check new commits on main or lab/terraform-network. A merge into main is a push. |
| `workflow_dispatch` | Enable a manual practice run. |
| `permissions: contents: read` | The validation token can read repository content. |
| `jobs` | Each named job runs on its own runner. A job can have dependencies. |
| `runs-on: ubuntu-latest` | GitHub supplies a temporary Linux machine. It has no access to files in Cloud Shell. |
| `timeout-minutes` | Stop a stuck validation job after 15 minutes or a release job after 5. |
| `steps` and `name` | Ordered tasks and their labels in the log. |
| `uses` and `with` | Invoke an action and supply its inputs. The long string after @ pins the action to one revision. |
| `run: |` | Execute a multiline shell script. `set -euo pipefail` stops on command failures, unset variables and failed pipelines. |

## 4. Understand validation

1. **Checkout** downloads the repository onto the runner. `persist-credentials: false` keeps the Git credential out of subsequent Git commands.
2. **Setup Terraform** installs Terraform 1.17.3 on that runner. Disabling the wrapper lets the scripts use Terraform directly. The Terraform CLI version is separate from the AzureRM provider version in each lock file.
3. **Shell checks** use `bash -n` to catch syntax errors without running the script. The remediation and shared-state suites then run scripts against local substitutes for Azure commands. A simulated rejection can be a passing test. Read the final result.
4. **Terraform checks** first run `fmt -check -recursive` to report formatting differences without rewriting files. For each folder, `init -input=false -backend=false -lockfile=readonly` prepares modules and providers without prompting, connecting to Azure state or rewriting the dependency locks. Provider downloads still need internet access. `validate` checks configuration consistency. `test` executes the scenarios in the test files. Our Azure tests use mock providers. Disabling a backend alone does not make arbitrary Terraform tests safe.

| Folder | At v0.2.0 | Example |
| --- | ---: | --- |
| governance | 25 | Reject a nonproduction identity in a production request |
| terraform/settings | 11 | Reject an invalid subnet address space |
| bootstrap | 2 | Check private state storage settings |
| terraform | 2 | Verify expected network layout |
| **Total** | **40** | Shell tests are separate |

These checks cannot prove that the training account can authenticate or that an Azure policy permits the deployment. Use the [fresh sandbox runbook](new-environment.md) for live verification.

## 5. Understand publishing

The `release` job has two gates. `needs: validate` waits for successful validation. Its `if` expression also requires a push to main with a head commit message starting with `Release v0.2.0 - Azure sandbox`. That prefix is specific to this release. Do not reuse it for another version.

Only the release job requests `contents: write`. GitHub supplies a short-lived token as `GH_TOKEN`. `GH_REPO` identifies the destination and `GITHUB_SHA` identifies the validated commit. The job fetches the release notes from that commit, checks for an existing tag and asks GitHub CLI to create the tag and [release](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/releases) together. No Terraform apply runs. A tag names a commit. The release is the published page with notes.

## 6. Diagnose a red check

For example, [run 2](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/actions/runs/52356298837) stopped at checkout. Git reported `couldn't find remote ref`. The runner had not downloaded the project, so none of the Terraform tests had executed. Check the Git revision and checkout logs before changing any Terraform files.

Open the first failed step and read the earliest error. For a formatting failure, run `terraform fmt -recursive` in a development checkout, review the diff and push a fix. For a test failure, find the failing run name and compare the expected and actual values. For a download failure, check connectivity and versions before retrying. If publishing stops on an existing tag, verify the tag and release before taking further action. Never move a published tag to make a retry pass.

Running checks and enforcing them are separate. A repository administrator can require the validation check in a branch ruleset after it has run. This workflow does not configure branch protection.

[GitHub workflow logs](https://docs.github.com/en/actions/how-tos/monitor-workflows/use-workflow-run-logs) · [Running manually](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow)

## 7. Compare a failed request with a corrected one

Open [run 8](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/actions/runs/52362998365/job/161959471633) and expand the Terraform step. Search for `review_internal_scope`. The test expected Terraform to accept a synthetic request carrying both `lab` and `internal`. The input rule in [request.tf](../governance/request.tf) requires the lab scope to stand alone. The governance suite ended with 25 passes and one failure. Later Terraform folders never ran in that job.

Compare the two [test cases](../governance/tests/request.tftest.hcl) at the end of the file. The corrected example uses internal alone and checks that review remains pending. The second case keeps the original invalid input and declares `expect_failures = [var.request]`. If the rule stops rejecting mixed scopes, this test will fail. These two cases and the two cost center checks from [PR #4](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/pull/4) bring the total to 29 governance tests and 44 Terraform tests across all four folders.

## 8. Require validation on main

**Repository administrator, in GitHub Settings.** This is a one-time setup. Check for existing main rules before creating a duplicate. [Open Rulesets](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/settings/rules). Choose **New ruleset → New branch ruleset**. Name it **Require Azure lab validation** and set enforcement to **Active**. Target the default branch (currently `main`) and leave the bypass list empty.

- Enable **Restrict deletions** and **Block force pushes**.
- Enable **Require a pull request before merging**. Set required approvals to zero for this solo lab. You still need a pull request.
- Enable **Require status checks to pass**. Add `validate` from GitHub Actions. Require the branch to be up to date. Leave `release` out because it skips pull requests.
- Review the target and save. Direct pushes to main will be blocked. Check the next pull request for the **Required** label beside validate.

An alternative for an administrator with authenticated GitHub CLI is to run this once from the updated repository root on a personal machine. The [ruleset file](../.github/rulesets/require-validation.json) is an API request body. Committing it alone does not enable enforcement. Choose either the UI or CLI path.

~~~bash
gh api --method POST repos/SteveAMarshall/azure-intelligent-operations-platform/rulesets --input .github/rulesets/require-validation.json
gh api repos/SteveAMarshall/azure-intelligent-operations-platform/rules/branches/main --jq '.[].type'
~~~

Expect `deletion`, `non_fast_forward`, `pull_request` and `required_status_checks`. Check the active rule in Settings to verify the exact check name and source. If you see a permission error, stop and ask the repository administrator.
