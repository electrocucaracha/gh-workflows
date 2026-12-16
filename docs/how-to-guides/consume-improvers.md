---
title: Consume and customize the workflow
parent: How-to guides
nav_order: 1
---

# Consume and customize the improvers workflow

Use a caller workflow when you want the upstream maintenance logic and prompts to stay centrally managed.

![Improvers workflow execution flow](../assets/improvers-workflow.png)

## Add the minimal caller

Create `.github/workflows/improvers.yml` in the consuming repository:

```yaml
name: "Maintenance: Code Base Quality Improvements"

"on":
  schedule:
    - cron: "0 0 15 * *"
  workflow_dispatch:

permissions: read-all

jobs:
  improvers:
    permissions:
      actions: read
      contents: write
      pull-requests: write
      issues: write
    uses: electrocucaracha/gh-workflows/.github/workflows/improvers.yml@main
    secrets: inherit
```

The called workflow needs `actions: read` to restore Engram memory artifacts from previous runs,
`contents: write` to push branches,
`pull-requests: write` to open pull requests,
and `issues: write` to create or update the perspective review issue and its label.
All four must be granted on the calling job.
Its `permissions` block sets omitted permissions to `none`,
even with workflow-level `permissions: read-all`.
The `secrets: inherit` setting makes the caller's `COPILOT_TOKEN` available to the reusable workflow.
See the [workflow permission catalog](../../.github/workflows/README.md#job-permissions) for every workflow's requirements.

### Enable workflow-file improvements (optional)

By default,
agents leave `.github/workflows/` unchanged because the built-in job token cannot push workflow-file updates.
Other improvements still run normally.
To enable workflow edits,
configure `WORKFLOW_TOKEN` with access to the consuming repository and **Contents: write**,
**Pull requests: write**,
and **Workflows: write**.
A classic personal access token needs the `workflow` scope as well as repository access.
Pass it through `secrets: inherit` or explicitly as `WORKFLOW_TOKEN`.
This token is separate from the Copilot authentication token.
Without it,
workflow-file suppression candidates are excluded,
and unexpected workflow edits fail before publication.

## Install the required agents

Keep these files in the consuming repository:

| File                                  | Used by                                    | Purpose                                                      |
| ------------------------------------- | ------------------------------------------ | ------------------------------------------------------------ |
| `.github/agents/janitor.agent.md`     | `reduce-tech-debt`, `remove-ignored-rules` | Removes dead code and complexity, and resolves suppressions. |
| `.github/agents/qa-subagent.agent.md` | `improve-code-coverage`                    | Finds coverage gaps and adds behavior-focused tests.         |

The agent names in their frontmatter must continue to resolve from the matrix values in the reusable workflow.
Copy both files again when their upstream definitions change.
Copy the eight reviewer persona definitions from upstream `.github/agents/` as well,
because `perspective-review` selects one of them at random.
All participating agents must include `"read"` and `"graphify/*"` in their frontmatter `tools` lists.
Refresh the janitor profile when upgrading:
it now includes CLI-compatible `"read"`,
`"edit"`,
and `"execute"` aliases alongside its Visual Studio Code tools.
Reviewer personas must not include `"execute"` or `"web/fetch"`.
The workflow rejects outdated reviewer profiles before invoking Copilot.
The workflow fails before spending Copilot tokens if a selected caller agent still has an old allowlist.
Reviewers return their findings without shell or GitHub MCP access;
CI creates or updates the "Perspective review" issue using the job token.
Failed or missing agent tool execution now fails the job instead of appearing as successful no-change work.
Session artifacts include the agent's actual `events.jsonl` trace for troubleshooting.
Coding agents leave validated changes uncommitted;
CI creates the branch,
commit,
and pull request without asking Copilot to approve Git publication commands.
Agents must use the requested Make targets for testing,
not unapproved direct Python or other language commands.

### Avoid repeating or reverting previous fixes

CI prepares bounded Git log,
blame,
commit patch,
and related issue/PR snapshots before starting an eligible agent.
Reviewers keep their existing shell-free tool permissions;
they inspect the generated `.improvers-context/` files through local read/search tools.
History lookups need no new secret;
artifact-backed memory additionally requires the `actions: read` grant shown above.

Agents must check the original rationale before changing or reporting covered code,
preserve intentional exceptions,
and avoid duplicating pending or resolved work.
They must justify a regression against current source rather than assume that a closed issue proves it is fixed.
When the bounded snapshot does not contain enough context,
they omit the proposal and explain the limitation.
Reports include a `Historical context` section with supporting commit and issue/PR references.
See the [history snapshot limits](../references/improvers-workflow.md#historical-context-and-related-work).

### Retain learnings between monthly runs

The workflow automatically restores Engram memory from the newest retained,
trusted default-branch snapshot and saves a new cumulative artifact after the agents finish.
Memory is not committed to your codebase.
All three coding tasks and the perspective reviewer read a bounded memory excerpt and return concise learnings for CI to store.
No agent-facing Engram MCP setup is needed.

Allow ninety-day artifact retention in your repository settings.
If the artifact expires or is deleted,
the next run logs a notice and starts fresh.
Other restore failures remain errors.
Only default-branch runs publish shared memory;
proposed changes remain explicitly unapproved observations until validated against current code.
See the [memory lifecycle and trust rules](../references/improvers-workflow.md#artifact-backed-engram-memory).

## Change the schedule

Edit only the caller's `schedule` entry.
GitHub Actions cron expressions use Coordinated Universal Time (UTC).
For example,
run at 03:30 UTC every Monday:

```yaml
on:
  schedule:
    - cron: "30 3 * * 1"
  workflow_dispatch:
```

Keep `workflow_dispatch` so maintainers can run the workflow on demand.

## Pin the reusable workflow

The `@main` reference receives upstream changes immediately.
For stable and auditable runs,
replace it with a release tag or full commit SHA:

```yaml
uses: electrocucaracha/gh-workflows/.github/workflows/improvers.yml@<release-tag-or-commit-sha>
```

Review upstream changes before updating the pinned reference.

## Control cost and coverage evidence

The default model is `mai-code-2-flash` (MAI Code 2 Flash),
using Copilot CLI 1.0.114.
Autopilot continuation is disabled,
and each agent step is limited to ten minutes.
Override the model or provide coverage generation on the calling job:

```yaml
with:
  coverage-command: make coverage
  coverage-report: coverage.out
```

Optionally set `model` to a model available to the token owner.
MAI Code 2 Flash is currently the lowest-priced model supported by Copilot CLI:
promotional pricing is $0.05 per million input tokens and $0.25 per million output tokens through May 17, 2027.
See [GitHub's model pricing](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing#pricing-tables).
Model availability depends on the token owner's plan and organization policy.

The coverage command must be trusted,
non-interactive workflow configuration.
Go repositories generate coverage automatically when no command is supplied.
For other languages,
use a command and report appropriate to the repository;
without coverage evidence,
the coverage agent is skipped with a notice.
Prefer a concise text report with uncovered function or line information.
Configured coverage generation failures fail the job rather than starting an agent without evidence.

Tasks skip existing open improvement pull requests and use bounded evidence plus a shallow Graphify query.
Graph queries use depth 1 and a 500-token output budget;
agents must stop and report unavailable or failing Graphify tools instead of silently scanning the repository.
Inspect native Copilot usage statistics in the agent step log and the per-task session log artifacts.
The merged metrics summary now includes actual per-model API calls and token counts,
AI credits,
API time,
tool failures,
and permission denials from the session trace.
Cached input is included in input tokens,
not added to them.
Interrupted or missing accounting is marked unavailable,
not zero;
skipped tasks are reported separately.
Agents now use native Git,
GitHub CLI,
and Make commands instead of RTK:
Copilot's command approvals cannot distinguish RTK subcommands.
See the [reference](../references/improvers-workflow.md#cost-controls-and-inputs) for all limits.

Consumers pinned to an older SHA must update their workflow reference to a release or commit containing these changes before the next execution.

## Use an organization secret

For several repositories,
an organization owner can create an Actions secret named `COPILOT_TOKEN` and grant access only to selected repositories.
Each caller can continue to use `secrets: inherit`.

The token remains tied to the account that generated it,
including its Copilot entitlement, premium-request allowance, and expiration.
Set `COPILOT_TOKEN_EXPIRES_AT` as an Actions variable to its actual expiration date.
For compatibility,
the workflow also accepts a same-named secret when the variable is unset.
The workflow fails if the date is missing,
less than 14 days away,
or more than 90 days away.
GitHub does not expose the secret's expiration metadata to workflow runs,
so update the variable whenever the token is rotated.
Rotate the token when its owner changes role or no longer maintains the automation.

## Troubleshoot a failed run

### The nested job requests a permission that is not allowed

If validation reports `run-improvers is requesting 'issues: write', but is only allowed 'issues: none'`,
add `issues: write` to the consuming workflow's calling job as shown above.
Reusable workflows cannot elevate permissions beyond the caller's grants.
Changing `COPILOT_TOKEN` will not resolve this validation error.

### Copilot authentication fails

- Confirm that `COPILOT_TOKEN` exists in the consuming repository or is accessible as an organization secret.
- Confirm that the token owner has an active Copilot subscription.
- Confirm that the fine-grained token has the account-level **Copilot Requests** permission.
- Confirm that `COPILOT_TOKEN_EXPIRES_AT` is a valid `YYYY-MM-DD` Actions variable and matches the secret's current expiration date.
- Confirm that organization policy permits Copilot CLI.
- Replace expired or revoked tokens.

### The custom agent is not found

Confirm both agent files exist on the ref that started the workflow,
under `.github/agents/` with their original filenames and valid frontmatter.

### Branch creation or pull request creation fails

Check **Settings** > **Actions** > **General** > **Workflow permissions**.
Confirm that organization or repository policy permits write operations from GitHub Actions.
Also confirm that branch protection and rulesets allow the automation to create its proposed branches.

### Validation fails

Run `make test` and `make lint` locally.
The workflow assumes those targets exist and are non-interactive.
Adapt the target repository's Makefile rather than changing the centrally managed prompt for one repository.
