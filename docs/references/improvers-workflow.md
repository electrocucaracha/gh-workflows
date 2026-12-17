---
title: Improvers workflow reference
parent: References
nav_order: 1
---

# Improvers workflow reference

## Reusable workflow

| Property                  | Value                                                                                                                                                                                  |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Path                      | `.github/workflows/improvers.yml`                                                                                                                                                      |
| Reusable entry point      | `workflow_call`                                                                                                                                                                        |
| Scheduled entry point     | Day 15 of each month at 00:00 UTC                                                                                                                                                      |
| Manual entry point        | `workflow_dispatch`                                                                                                                                                                    |
| Runner                    | `ubuntu-latest`                                                                                                                                                                        |
| Concurrency               | One active run per Git ref                                                                                                                                                             |
| Required secret           | `COPILOT_TOKEN`                                                                                                                                                                        |
| Required job permissions  | Memory restore: `actions: read`, `contents: read`; coding: `contents: write`, `pull-requests: write`, `issues: read`; review: `contents: read`, `pull-requests: read`, `issues: write` |
| Required Actions variable | `COPILOT_TOKEN_EXPIRES_AT`                                                                                                                                                             |

Grant the union of the required permissions on the consuming workflow's calling job.
The perspective review uses a separate job restricted to `contents: read`,
`pull-requests: read`,
and `issues: write`.
It does not receive code-write or pull-request-write permissions.
See the [workflow permission catalog](../../.github/workflows/README.md#job-permissions) for caller inheritance rules and requirements for the other workflows.

## Improvement jobs

The matrix runs all entries independently because `fail-fast` is disabled.

| Matrix ID               | Agent         | Branch                   | Pull request title                            | Validation                  |
| ----------------------- | ------------- | ------------------------ | --------------------------------------------- | --------------------------- |
| `reduce-tech-debt`      | `janitor`     | `tech-debt-reduction`    | `chore: reduce technical debt`                | `make test`                 |
| `remove-ignored-rules`  | `janitor`     | `remove-ignored-rules`   | `chore: remove unnecessary rule suppressions` | `make test` and `make lint` |
| `improve-code-coverage` | `qa-subagent` | `increase-code-coverage` | `test: increase code coverage`                | `make test`                 |

Each coding task is limited to one improvement;
coverage adds at most three tests for one function.
The separate perspective review job reports at most three findings in one area.
Tasks do not delegate to subagents or run mutation testing.

## Cost controls and inputs

Reusable callers can configure:

| Input              | Default            | Purpose                                                                                |
| ------------------ | ------------------ | -------------------------------------------------------------------------------------- |
| `model`            | `mai-code-2-flash` | Optional override; model must be available to the token owner.                         |
| `coverage-command` | Empty              | Trusted shell command that generates a coverage report.                                |
| `coverage-report`  | `coverage.out`     | Report path used after the command, or an existing report when no command is supplied. |

Manual dispatch intentionally has no inputs to satisfy GitHub Actions security policy.
It uses the default model and coverage settings.

Autopilot continuation is disabled.
The agent step has a ten-minute timeout and each matrix job has a twenty-minute timeout.
These are runtime safeguards,
not exact token or spending limits.
The workflow calls the pinned upstream CLI action directly,
so these controls do not depend on a separately released version of the shared Graphify wrapper.

Before starting an agent,
ordinary CI commands check for an existing open pull request on its improvement branch and skip duplicate work.
Suppression discovery supplies at most eighty candidate lines and skips the agent if no candidates exist.
Go repositories automatically run `go test ./...` with a temporary coverage profile and provide uncovered function summaries;
fully covered Go repositories skip the coverage agent.
Other repositories must provide an existing report or configure `coverage-command` and `coverage-report`.
Missing coverage evidence skips the agent with an explicit notice;
a configured command failure or missing generated report fails the job.
Non-Go report excerpts are limited to 160 lines of at most 500 characters each.

The generated `.improvers-evidence.txt` is excluded from Git and must not be committed.
Treat coverage commands as trusted workflow configuration,
not untrusted issue or pull request text.
Workflow files are excluded from suppression candidates by default.
Without an optional `WORKFLOW_TOKEN`,
agents must choose improvements outside `.github/workflows/`,
and CI rejects any workflow-file diff before publication.
To enable these edits,
provide a repository token with **Contents: write**,
**Pull requests: write**,
and **Workflows: write** (or a classic token's `workflow` scope).
The built-in job token cannot push workflow-file changes;
increasing `contents` permissions does not grant that capability.

## Setup performed on the runner

Eligible coding jobs:

1. Checks out the consuming repository with full history and without persisted credentials.
1. Generates bounded task evidence and skips unnecessary agent work.
1. Prepares read-only Git history and related-work snapshots in CI before invoking Copilot.
1. Downloads the bounded Engram memory context prepared once for this run.
1. Installs Graphify and generates a code-only graph for eligible tasks.
1. Checks that the selected caller agent explicitly allows `"read"` and `"graphify/*"`.
1. Approves workspace file access and the four read-only Graphify navigation tools separately from tool visibility.
1. Runs Copilot CLI 1.0.114 with the low-cost `mai-code-2-flash` model and bounded task prompt.
1. Verifies successful agent tool execution and a final report before accepting the result.
1. Publishes the local diff through ordinary CI Git commands,
   using the bot commit identity and job token (or optional `WORKFLOW_TOKEN`).
   No diff means no pull request.
   Commit hooks remain enabled,
   and commit/push/pull-request failures fail the job.
1. Records model usage,
   AI credits,
   API duration,
   tool failures,
   permission denials,
   the Graphify graph size (nodes, edges, and communities),
   and per-tool Graphify calls, failures, and result size from the session events even when the job fails.
1. Uploads metrics,
   process logs,
   and the session's `events.jsonl` tool-call trace with distinct names per matrix entry.

The summary job merges available metrics into the GitHub Actions job summary even when a coding or review job fails.
Native Copilot usage statistics remain visible in the agent step's log;
session log artifacts are retained for seven days.
The metrics summary reads the last `session.shutdown` accounting snapshot once,
without summing duplicate per-agent or provider copies.
Per-model API calls,
input,
cached input,
output,
and reasoning tokens are reported separately.
Cached input is already included in input tokens;
reasoning is a subset of output.
AI credits use `totalNanoAiu / 1,000,000,000`,
not premium-request units or model prices.
Skipped agents explicitly report no usage;
missing traces or interrupted sessions report usage as unavailable rather than zero.
These CLI-reported values are not an invoice.
Task duration does not represent the Copilot bill.
The workflow no longer runs plain `ccusage`,
which does not measure these Copilot sessions.
MAI Code 2 Flash is currently available at promotional pricing through May 17, 2027;
see [GitHub's model pricing](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing#pricing-tables).
Model access depends on the token owner's plan and organization policy.
Coding agents use bounded local shell tools,
and the review agent uses only local read/search and Graphify tools.
CI publishes the validated final review through GitHub CLI using the job token,
updating the existing open "Perspective review" issue rather than creating a duplicate.
The built-in GitHub MCP is disabled to avoid its remote transport header mismatch.
All jobs restrict paths to the workspace and allow network access only to GitHub domains.
The explicitly configured local Graphify server remains enabled,
with `tools: ["*"]` at the server layer and `graphify/*` in agent allowlists.
Each agent must make a task-specific query with depth 1 and a 500-token output budget,
stop on tool unavailability or failure,
and identify actual Graphify calls in its final response.

The shared Graphify setup action checks initialization,
discovers all four navigation tools,
and executes a bounded read-only `query_graph` call.
This validates the server but does not prove Copilot used it.
The workflow separately checks the agent's own session events for a completed Graphify query,
a repository read,
and a nonempty final report.
Missing traces,
failed or unfinished tool calls,
and aborted sessions fail the job even when Copilot exits zero.
An evidence-backed no-improvement result remains successful;
a pull request is not required in that case.

## Historical context and related work

Reviewers remain shell-free.
CI performs Git and GitHub lookups and writes the generated `.improvers-context/` directory,
which is excluded from Git and publication and included in session artifacts.
No new secret is required;
the job token reads issues and pull requests,
including closed and merged work.

The snapshot covers up to eight text files from the supplied task inventory or candidate list,
prioritizing files touched by the twenty most recent matching commits.
Each file receives a two-hundred-line blame window,
centered near the first supplied candidate line when available,
and its three most recent file commits.
Blame ignores whitespace-only edits.
Commit messages,
up to eighty patch lines per file and commit,
and up to two associated pull requests are collected for at most twelve unique recent or blamed commits.
CI also includes ten recent issues,
ten recent pull requests,
and up to eight local issue or pull request references found in commit messages or associated PR bodies.
Bodies and messages are bounded,
and truncation or missing commit records is explicit.
Discussion comments and review threads are not collected.
GitHub lookup failures fail preparation rather than silently supplying empty context.

Before inspecting candidate files or selecting a change,
Copilot must read the memory context,
index,
related-work snapshot,
and at least one listed file snapshot using `view`
(unless the index contains no files).
The verifier checks these actual tool calls
and fails the task if a required read is missing.
It must preserve the rationale behind previous fixes and intentional exceptions,
avoid duplicating pending or resolved work,
and verify a suspected regression against the checked-out source.
A closed issue or merged PR alone does not establish that the current code is correct.
Conversely,
missing or ambiguous history is not proof that a change is safe:
the agent omits claims outside the covered files,
blame ranges,
or available introducing commits and reports the limitation.

Final reports include a `Historical context` section with commit SHAs,
issue or PR links,
and why the finding or change remains valid.
Session verification requires actual snapshot reads and this report section;
it cannot automatically establish that the agent's interpretation of the evidence is correct.

## Artifact-backed Engram memory

The workflow uses Engram 3.7.2 through ordinary CI commands,
not an agent-facing MCP server.
The Linux binary is pinned and checked against a fixed SHA-256 digest.
No new secret,
agent tool permission,
cloud service,
or repository memory file is required.
Callers must grant `actions: read` so preparation can retrieve artifacts from previous runs.

Before the agents start,
a preparation job looks through the latest one hundred artifacts named `improvers-engram-memory`.
It restores the newest unexpired snapshot from a completed run of the same caller workflow,
in the same repository,
on its default branch,
triggered by a schedule,
manual dispatch,
or reusable workflow call.
An overall failed run can still contain a usable snapshot:
only individually verified agent reports contribute new observations.
Artifacts from pull requests,
other branches,
or other workflows are not used.
Missing or expired snapshots produce a notice and a fresh database;
API,
download,
and import failures fail preparation rather than silently resetting memory.

Engram imports the JSON snapshot into an ephemeral SQLite database.
CI shares its cumulative export and a context excerpt capped at twelve thousand characters with this run through a one-day artifact.
Each coding agent and the perspective reviewer must read `.improvers-context/memory/context.md`
and return one `Learnings and decisions` section with at most three concise,
evidence-backed learnings,
limited to two thousand characters in total.
`None.` records that there is nothing durable to retain.
CI checks the memory read and the section before accepting a memory proposal.

The summary job is the only persistent-memory writer.
On the default branch,
it imports the original snapshot,
adds available verified proposals from the parallel jobs,
and uploads a cumulative `memory.json` as `improvers-engram-memory`,
with ninety-day retention.
Missing proposals leave previous memory intact.
This avoids parallel database writes and preserves learnings across monthly runs without committing generated state.
The repository's artifact retention policy must allow ninety days.
The one-day base and proposal artifacts are temporary handoffs;
reruns after their expiry require a fresh workflow run.

Memories are untrusted observations,
not approved architecture decisions.
Each saved entry includes its task,
source run URL,
and checked-out commit,
and explicitly notes that proposed changes may not have been merged.
Agents must revalidate memories against current code and history.
Only the bounded learning section is saved,
not raw prompts or session logs;
agents are instructed not to include secrets.
Artifact access follows repository access,
so do not put confidential information in public-repository memory.
Deleting or expiring every snapshot loses earlier learnings;
the next run recreates memory from new observations as intended.

Validate workflow cost-control branches locally without calling Copilot:

```bash
ruby -EUTF-8 ci/test_improvers.rb
node --test ci/test_graphify.mjs
actionlint .github/workflows/improvers.yml
```

To also exercise two complete import,
context,
save,
and export cycles against an installed Engram 3.7.2 binary:

```bash
ENGRAM_TEST_BINARY="$(command -v engram)" ruby -EUTF-8 ci/test_improvers.rb
```

## Copilot CLI policy

Coding agents use an explicit allowlist for read-only Git inspection and the Make executable.
They edit and validate locally,
but do not stage,
commit,
push,
or create pull requests.
CI handles those operations after successful session verification,
avoiding interactive CLI approvals for Git configuration overrides and commit commands.
Make targets are constrained by the task prompt,
not by CLI command approvals,
which recognize `make` but not individual targets.
Run validation through the specified Make targets rather than direct language runners,
which are not approved.
Agents stop on a permission denial rather than retrying commands with disabled hooks or signing.
RTK installation and automatic command rewriting are disabled:
the CLI treats wrapped commands as `rtk`,
so approving individual RTK subcommands does not work.
Approving the entire RTK executable would also permit its arbitrary-command proxy.
The review agent has no shell execution or web-fetch capability;
only its deterministic publication step can write a GitHub issue.
All jobs restrict paths to the checked-out workspace and URLs to GitHub.
CLI `available-tools` uses concrete names such as `view`,
`rg`,
`glob`,
and `bash`,
not the `read`/`search`/`execute` aliases supported in agent frontmatter.
Visibility alone does not grant execution permission;
workspace-scoped `permissions-config.json` entries approve reads,
coding writes and approved commands,
and the four Graphify navigation tools.

Run this workflow only against repositories where generated changes receive human review.

## Agent files

The workflow expects the consuming repository to provide:

```text
.github/agents/janitor.agent.md
.github/agents/qa-subagent.agent.md
```

Custom agents are repository-scoped configuration.
They are not loaded from the repository that hosts the reusable workflow because the checkout step operates on the caller's repository.
The randomly selected reviewer persona must also exist in the caller's `.github/agents/` directory.
Refresh the caller copies when upgrading.
Every selected profile needs `"read"` and `"graphify/*"` in its tool allowlist,
and review personas must not allow `"execute"` or `"web/fetch"`.
The workflow rejects a selected profile that grants either capability.
Refresh the janitor profile in particular:
its older VS Code-only read/edit/execute entries are not sufficient for CLI execution.
The review prompt overrides older persona instructions to publish via `gh`;
the agent returns the report and CI handles publication.

## Token behavior

The current workflow supplies `${{ secrets.COPILOT_TOKEN }}` through the action's `copilot-token` input.
The upstream action now marks that input as deprecated and supports the job's built-in `GITHUB_TOKEN` when `copilot-requests: write` is granted.
Until this reusable workflow is migrated,
consumers must configure `COPILOT_TOKEN` as documented in the [setup tutorial](../tutorials/quickstart.md).
The workflow also requires `COPILOT_TOKEN_EXPIRES_AT`,
an Actions variable matching the actual secret expiration date.
It fails if the expiration is outside a 14-to-90-day window.

## Source links

- [Reusable workflow source](https://github.com/electrocucaracha/gh-workflows/blob/main/.github/workflows/improvers.yml)
- [Janitor agent source](https://github.com/electrocucaracha/gh-workflows/blob/main/.github/agents/janitor.agent.md)
- [QA agent source](https://github.com/electrocucaracha/gh-workflows/blob/main/.github/agents/qa-subagent.agent.md)
- [Example consumer](https://github.com/electrocucaracha/ai-prepare-commit-msg/blob/main/.github/workflows/improvers.yml)
