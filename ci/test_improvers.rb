# frozen_string_literal: true

# SPDX-license-identifier: Apache-2.0
require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

workflow = YAML.load_file(File.expand_path("../.github/workflows/improvers.yml", __dir__))
events = workflow.fetch("on") { workflow.fetch(true) }
raise "Manual dispatch inputs must remain empty" unless events.fetch("workflow_dispatch") == {}
raise "Reusable workflow inputs must remain available" unless events.dig("workflow_call",
                                                                         "inputs")&.keys == ["model",
                                                                                             "coverage-command", "coverage-report"]
raise "Model must default to the low-cost coding model" unless events.dig("workflow_call", "inputs", "model",
                                                                         "default") == "mai-code-2-flash"
raise "Token expiration secret must remain optional" unless events.dig("workflow_call", "secrets",
                                                                       "COPILOT_TOKEN_EXPIRES_AT") == {
  "required" => false
}
raise "Workflow-edit token must be optional" unless events.dig("workflow_call", "secrets", "WORKFLOW_TOKEN", "required") == false

job = workflow.fetch("jobs").fetch("run-improvers")
steps = job.fetch("steps")
review_job = workflow.fetch("jobs").fetch("perspective-review")
review_steps = review_job.fetch("steps")
expiry_env = "${{ vars.COPILOT_TOKEN_EXPIRES_AT || secrets.COPILOT_TOKEN_EXPIRES_AT }}"
raise "Coding job must accept the documented variable and legacy secret" unless steps.find { |step|
  step["name"] == "Validate Copilot token expiration"
}.fetch("env").fetch("TOKEN_EXPIRES_AT") == expiry_env
raise "Review job must accept the documented variable and legacy secret" unless review_steps.find { |step|
  step["name"] == "Validate Copilot token expiration"
}.fetch("env").fetch("TOKEN_EXPIRES_AT") == expiry_env
script = steps.find { |step| step["id"] == "evidence" }.fetch("run")
agent = steps.find { |step| step["id"] == "copilot" }
raise "Autopilot must be disabled" unless agent.fetch("with").fetch("autopilot") == false
raise "Agent timeout changed" unless agent.fetch("timeout-minutes") == 10
model_expression = "${{ inputs.model || 'mai-code-2-flash' }}"
raise "Coding job must use the low-cost model by default" unless agent.fetch("with").fetch("model") == model_expression
raise "Coding job must use a CLI version that supports MAI Code 2 Flash" unless agent.fetch("with").fetch(
  "copilot-version"
) == "1.0.114"

graphify = JSON.parse(agent.fetch("with").fetch("mcp-config")).fetch("mcpServers").fetch("graphify")
raise "Graphify transport missing" unless graphify.fetch("type") == "local"
raise "Graphify tools disabled" unless graphify.fetch("tools") == ["*"]

setup = steps.find { |step| step["name"] == "Generate repository map with Graphify" }
raise "Graphify must only run for eligible tasks" unless setup.fetch("if") == "steps.evidence.outputs.run == 'true'"

guard = steps.find { |step| step["name"] == "Check agent Graphify access" }.fetch("run")
Dir.glob(File.expand_path("../.github/agents/*.agent.md", __dir__)).each do |path|
  profile = YAML.load(File.read(path).split("---", 3)[1])
  raise "#{path}: Graphify tools excluded" unless profile.fetch("tools").include?("graphify/*")

  output, status = Open3.capture2e({ "AGENT" => File.basename(path, ".agent.md") }, "bash", "-e", "-o", "pipefail",
                                   "-c", guard)
  raise "#{path}: Graphify guard rejected valid profile\n#{output}" unless status.success?
end
Dir.mktmpdir("graphify-allowlist-test") do |dir|
  FileUtils.mkdir_p("#{dir}/.github/agents")
  File.write("#{dir}/.github/agents/old.agent.md", "---\ntools: [read, search]\n---\n")
  output, status = Open3.capture2e({ "AGENT" => "old" }, "bash", "-e", "-o", "pipefail", "-c", guard, chdir: dir)
  raise "Stale caller allowlist must fail explicitly" if status.success? || !output.include?("::error::Refresh")
end
wrapper = YAML.load_file(File.expand_path("../.github/actions/run-copilot-agent/action.yml", __dir__))
wrapper_cli = wrapper.fetch("runs").fetch("steps").find { |step| step["id"] == "copilot" }
wrapper_config = wrapper_cli.fetch("with")
raise "Shared wrapper MCP configuration differs" unless JSON.parse(wrapper_config.fetch("mcp-config")).fetch("mcpServers").fetch("graphify") == graphify
raise "Shared wrapper must reject stale agents" unless wrapper.fetch("runs").fetch("steps").first.fetch("run") == guard
raise "Graphify must precede Copilot" unless steps.index(setup) < steps.index(agent)
raise "Graphify prompt missing" unless agent.fetch("with").fetch("prompt").include?("call graphify/query_graph")
raise "Coding jobs must not have issue permissions" if job.fetch("permissions").key?("issues")
raise "Coding token expiration check missing" unless steps.any? { |step|
  step.fetch("name", "") == "Validate Copilot token expiration"
}
raise "Review job must not have write access to code or pull requests" unless review_job.fetch("permissions") == {
  "contents" => "read", "issues" => "write"
}
raise "Review task remains in coding matrix" if job.fetch("strategy").fetch("matrix").fetch("include").any? { |task|
  task.fetch("id") == "perspective-review"
}
raise "Review token expiration check missing" unless review_steps.any? { |step|
  step.fetch("name", "") == "Validate Copilot token expiration"
}

review_agent = review_steps.find { |step| step["id"] == "copilot" }.fetch("with")
raise "Review job must use the low-cost model by default" unless review_agent.fetch("model") == model_expression
raise "Review job must use a CLI version that supports MAI Code 2 Flash" unless review_agent.fetch(
  "copilot-version"
) == "1.0.114"
raise "Review tools must be read-only" unless review_agent.fetch("allow-all-tools") == false && review_agent.fetch("available-tools") == "view,rg,glob,graphify/*"
raise "Review job must not allow arbitrary URLs" unless review_agent.fetch("allow-all-urls") == false && review_agent.fetch("allowed-urls") == "api.github.com,github.com"
raise "Review must bypass the failing built-in GitHub MCP" unless review_agent.fetch("disable-builtin-mcps") == true && !review_agent.key?("add-github-mcp-toolsets")
raise "Coding tools must use CLI names, not profile aliases" unless agent.fetch("with").fetch("available-tools") == "view,rg,glob,edit,apply_patch,create,bash,read_bash,list_bash,stop_bash,graphify/*"
raise "Shared wrapper must use the same CLI tool names" unless wrapper_config.fetch("available-tools") == agent.fetch("with").fetch("available-tools")

review_personas = %w[
  accessibility-specialist security-auditor performance-engineer
  site-reliability-engineer junior-developer technical-writer
  compliance-reviewer skeptical-staff-engineer
]
review_personas.each do |name|
  path = File.expand_path("../.github/agents/#{name}.agent.md", __dir__)
  profile = YAML.load(File.read(path).split("---", 3)[1])
  raise "#{name}: review persona has shell execution" if profile.fetch("tools").include?("execute")
  raise "#{name}: review persona has web access" if profile.fetch("tools").include?("web/fetch")
end
raise "Shared wrapper must disable unrestricted tools" unless wrapper_config.fetch("allow-all-tools") == false
raise "RTK auto-rewriting would invalidate native command approvals" if steps.any? { |step|
  step.fetch("uses", "").include?("/setup-rtk@")
}
[
  ["Coding workflow", steps, agent, [
    "git grep", "git status", "git diff", "make"
  ]],
  ["Shared wrapper", wrapper.fetch("runs").fetch("steps"), wrapper_cli, [
    "git diff", "gh issue list", "gh issue create", "gh issue edit",
    "gh issue comment", "gh label create", "jq", "find", "grep",
    "cat", "awk", "sed", "head", "tail"
  ]]
].each do |name, command_steps, cli, commands|
  approvals = command_steps.find { |step| step["name"] == "Configure Copilot command approvals" }
  raise "#{name}: command approvals must precede Copilot" unless approvals && command_steps.index(approvals) < command_steps.index(cli)
  raise "#{name}: allowed-tools must not reach upstream shell splitting" if cli.fetch("with").key?("allowed-tools")
  if name == "Coding workflow"
    raise "Command approvals and Copilot must only run for eligible tasks" unless [approvals, cli].all? { |step|
      step.fetch("if") == "steps.evidence.outputs.run == 'true'"
    }
  end

  Dir.mktmpdir("copilot-approvals-test") do |dir|
    home = "#{dir}/home with spaces"
    workspace = "#{dir}/workspace with spaces"
    FileUtils.mkdir_p(workspace)
    system("git", "init", "-q", workspace, exception: true)
    root = File.realpath(workspace)
    env = approvals.fetch("env").merge("HOME" => home, "GITHUB_WORKSPACE" => workspace,
                                      "GITHUB_ENV" => "#{dir}/env")
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", approvals.fetch("run"),
                                    chdir: workspace)
    raise "#{name}: command approval setup failed\n#{output}" unless status.success?

    permissions = JSON.parse(File.read("#{home}/.copilot/permissions-config.json"))
    expected = { "locations" => { root => {
      "tool_approvals" => [
        { "kind" => "commands", "commandIdentifiers" => commands }, { "kind" => "read" }, { "kind" => "write" }
      ] + %w[query_graph get_node get_neighbors shortest_path].map { |tool|
        { "kind" => "mcp", "serverName" => "graphify", "toolName" => tool }
      }
    } } }
    raise "#{name}: command approvals changed or escaped workspace scope" unless permissions == expected
  end
  puts "PASS #{name} workspace-scoped command approvals"
end
review_approvals = review_steps.find { |step| step["name"] == "Configure Copilot read-only approvals" }
Dir.mktmpdir("review-approvals-test") do |dir|
  system("git", "init", "-q", dir, exception: true)
  env = { "HOME" => "#{dir}/home with spaces", "GITHUB_WORKSPACE" => dir, "GITHUB_ENV" => "#{dir}/env" }
  output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", review_approvals.fetch("run"), chdir: dir)
  raise "Read-only approvals failed\n#{output}" unless status.success?

  approvals = JSON.parse(File.read("#{env.fetch('HOME')}/.copilot/permissions-config.json")).dig("locations", File.realpath(dir), "tool_approvals")
  expected = [{ "kind" => "read" }] + %w[query_graph get_node get_neighbors shortest_path].map { |tool|
    { "kind" => "mcp", "serverName" => "graphify", "toolName" => tool }
  }
  raise "Reviewer permissions must approve reads and navigation only" unless approvals == expected
end

verification = steps.find { |step| step["name"] == "Verify Copilot tool execution" }.fetch("run")
[review_steps, wrapper.fetch("runs").fetch("steps")].each do |session_steps|
  raise "Session verification must stay consistent" unless session_steps.find { |step|
    step["name"] == "Verify Copilot tool execution"
  }.fetch("run") == verification
end
report = "## Persona\nJunior Developer\n## Findings\nNo safe improvement found.\n## Recommendations\nNone.\n## Out of Scope\nOther areas.\n"
calls = [
  { type: "tool.execution_start", data: { toolCallId: "read", toolName: "view" } },
  { type: "tool.execution_complete", data: { toolCallId: "read", success: true } },
  { type: "tool.execution_start", data: {
    toolCallId: "graph", toolName: "graphify-query_graph",
    mcpServerName: "graphify", mcpToolName: "query_graph"
  } },
  { type: "tool.execution_complete", data: { toolCallId: "graph", success: true } }
]
final = { type: "assistant.message", data: { content: report } }
{
  "verified no-change" => [calls + [final], true],
  "claimed Graphify use without execution" => [[final], false],
  "failed Graphify" => [calls[0...-1] + [
    { type: "tool.execution_complete", data: { toolCallId: "graph", success: false } }, final
  ], false],
  "unfinished Graphify" => [calls[0...-1] + [final], false],
  "no repository reads" => [calls[2..-1] + [final], false],
  "session failure" => [calls + [{ type: "session.error", data: { message: "permission denied" } }, final], false],
  "failed shell command" => [calls + [
    { type: "tool.execution_start", data: { toolCallId: "shell", toolName: "bash" } },
    { type: "tool.execution_complete", data: { toolCallId: "shell", success: true, shellExecution: { exitCode: 1 } } }, final
  ], false],
  "missing final report" => [calls, false],
  "unfinished conversation" => [[final] + calls, false],
  "missing trace" => [nil, false]
}.each do |name, (events, success)|
  Dir.mktmpdir("copilot-session-test") do |dir|
    session = "#{dir}/.copilot/session-state/test-session"
    FileUtils.mkdir_p(session)
    File.write("#{session}/events.jsonl", events.map { |event| JSON.generate(event) }.join("\n")) if events
    env = { "HOME" => dir, "COPILOT_SESSION_ID" => "test-session", "RUNNER_TEMP" => dir }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", verification)
    raise "#{name}: unexpected verification result\n#{output}" unless status.success? == success
    raise "Final report changed" if success && File.read("#{dir}/copilot-result.md") != "#{report}\n"
  end
  puts "PASS #{name}"
end

pr_step = steps.find { |step| step["name"] == "Publish improvement pull request" }
raise "Publishing must use a separate optional repository token" unless pr_step.dig("env", "GH_TOKEN") == "${{ secrets.WORKFLOW_TOKEN || github.token }}"
raise "Publishing must follow session verification" unless steps.index(pr_step) > steps.index(steps.find { |step| step["id"] == "verify" })
%w[change no-change workflow-blocked workflow-authorized hook-failure push-failure pr-failure].each do |scenario|
  Dir.mktmpdir("improvers-publish-test") do |dir|
    workspace = "#{dir}/repo"
    remote = "#{dir}/remote.git"
    FileUtils.mkdir_p(["#{dir}/bin", "#{workspace}/.git"])
    env = {
      "HOME" => dir, "GIT_CONFIG_NOSYSTEM" => "1",
      "PATH" => "#{dir}/bin:#{ENV.fetch('PATH')}", "RUNNER_TEMP" => dir,
      "GH_TOKEN" => "test-token", "GH_CALLS" => "#{dir}/gh-calls",
      "BRANCH" => "improver-test", "TITLE" => "test: improve repository", "DEFAULT_BRANCH" => "main",
      "ALLOW_WORKFLOW_EDITS" => (scenario == "workflow-authorized").to_s,
      "COVERAGE_REPORT" => "coverage.out",
      "FAIL_PR" => (scenario == "pr-failure").to_s
    }
    git = lambda do |*args|
      output, status = Open3.capture2e(env, "git", *args, chdir: workspace)
      raise "Git fixture failed: #{args.inspect}\n#{output}" unless status.success?
      output.strip
    end
    git.call("init", "-q", "-b", "main")
    git.call("config", "user.name", "Test")
    git.call("config", "user.email", "test@example.invalid")
    File.write("#{workspace}/main.txt", "original\n")
    File.write("#{workspace}/obsolete.txt", "obsolete\n")
    git.call("add", "main.txt", "obsolete.txt")
    git.call("commit", "-qm", "Initial")
    original = git.call("rev-parse", "HEAD")
    git.call("init", "-q", "--bare", remote)
    git.call("remote", "add", "origin", scenario == "push-failure" ? "#{dir}/missing.git" : remote)
    File.write("#{dir}/bin/gh", <<~'SH')
      #!/bin/bash
      set -eu
      [ "$GH_TOKEN" = test-token ]
      printf '%s\n' "$*" >> "$GH_CALLS"
      if [ "$1 $2" = "pr create" ] && [ "$FAIL_PR" = true ]; then exit 1; fi
    SH
    FileUtils.chmod(0755, "#{dir}/bin/gh")
    File.write("#{dir}/copilot-result.md", "Validated focused improvement.\n")
    File.write("#{workspace}/.git/info/exclude", "/graphify-out/\n/.improvers-evidence.txt\n")
    FileUtils.mkdir_p("#{workspace}/graphify-out")
    File.write("#{workspace}/graphify-out/graph.json", "{}")
    File.write("#{workspace}/.improvers-evidence.txt", "generated evidence\n")
    File.write("#{workspace}/coverage.out", "generated coverage\n")
    if scenario.start_with?("workflow-")
      FileUtils.mkdir_p("#{workspace}/.github/workflows")
      File.write("#{workspace}/.github/workflows/ci.yml", "name: test\n")
    elsif scenario != "no-change"
      File.write("#{workspace}/main.txt", "improved\n")
      if scenario == "change"
        File.write("#{workspace}/new [test].txt", "new test\n")
        File.delete("#{workspace}/obsolete.txt")
      end
    end
    if scenario == "hook-failure"
      File.write("#{workspace}/.git/hooks/pre-commit", "#!/bin/sh\nexit 1\n")
      FileUtils.chmod(0755, "#{workspace}/.git/hooks/pre-commit")
    end
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", pr_step.fetch("run"), chdir: workspace)
    success = %w[change no-change workflow-authorized].include?(scenario)
    raise "#{scenario}: unexpected publication status\n#{output}" unless status.success? == success
    calls = File.exist?("#{dir}/gh-calls") ? File.read("#{dir}/gh-calls") : ""
    if scenario == "no-change" || scenario == "workflow-blocked"
      raise "#{scenario}: publication must not start" unless calls.empty? && git.call("rev-parse", "HEAD") == original
    elsif %w[change workflow-authorized].include?(scenario)
      raise "Pull request not created" unless calls.include?("pr create")
      raise "Bot identity missing" unless git.call("log", "-1", "--format=%ae") == "41898282+github-actions[bot]@users.noreply.github.com"
      raise "Commit trailer missing" unless git.call("log", "-1", "--format=%B").include?("Co-authored-by: Copilot")
      raise "Generated files committed" if git.call("ls-tree", "-r", "--name-only", "HEAD").match?(/graphify-out|improvers-evidence|coverage\.out/)
      if scenario == "change"
        tree = git.call("ls-tree", "-r", "--name-only", "HEAD")
        raise "New file or deletion was lost" unless tree.include?("new [test].txt") && !tree.include?("obsolete.txt")
      end
      raise "Branch not pushed" unless git.call("--git-dir=#{remote}", "rev-parse", "refs/heads/improver-test") == git.call("rev-parse", "HEAD")
    else
      raise "#{scenario}: should not create a PR" if scenario != "pr-failure" && calls.include?("pr create")
    end
  end
  puts "PASS CI publication #{scenario}"
end

metrics = steps.find { |step| step["name"] == "Collect Copilot usage metrics" }.fetch("run")
review_metrics = review_steps.find { |step| step["name"] == "Record review metrics" }.fetch("run")
raise "Coding and review usage collection must match" unless metrics.sub('"metrics-${{ matrix.id }}.md"', "metrics-perspective-review.md") == review_metrics
usage = {
  totalNanoAiu: 895097000, aiCreditsStatus: "complete", totalApiDurationMs: 115474,
  modelMetrics: {
    "mai-code-2-flash" => {
      requests: { count: 32, cost: 1 },
      usage: { inputTokens: 760920, cacheReadTokens: 681984, outputTokens: 6377, reasoningTokens: 3249 }
    }
  }
}
usage_event = { type: "session.shutdown", data: usage.merge(accountingSnapshot: usage) }
usage_tools = [
  { type: "tool.execution_complete", data: { success: true, shellExecution: { exitCode: 0 } } },
  { type: "tool.execution_complete", data: { success: false } },
  { type: "permission.completed", data: { result: { kind: "denied-no-approval-rule-and-could-not-request-from-user" } } }
]
{
  "recorded accounting shape" => [usage_tools + [usage_event], true, "AI credits: 0.895097 (status: complete)."],
  "missing shutdown" => [[{ type: "session.start" }], true, "Usage unavailable"],
  "missing trace" => [nil, true, "::warning::Copilot session trace is missing"],
  "skipped" => [nil, false, "Skipped; no Copilot usage."],
  "missing credit field" => [[{ type: "session.shutdown", data: { modelMetrics: {} } }], true, "AI credits: unavailable"],
  "zero credits" => [[{ type: "session.shutdown", data: usage.merge(totalNanoAiu: 0) }], true, "AI credits: 0 "]
}.each do |name, (events, ran, expected)|
  Dir.mktmpdir("improvers-metrics-test") do |dir|
    FileUtils.mkdir_p("#{dir}/.copilot/session-state/test")
    File.write("#{dir}/.copilot/session-state/test/events.jsonl", events.map { |event| JSON.generate(event) }.join("\n")) if events
    env = {
      "HOME" => dir, "COPILOT_SESSION_ID" => "test", "GITHUB_STEP_SUMMARY" => "#{dir}/summary",
      "METRICS_NAME" => "Test task", "MODEL" => "mai-code-2-flash", "AGENT_RAN" => ran.to_s,
      "CLI_OUTCOME" => "success", "VERIFY_OUTCOME" => "failure"
    }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", review_metrics, chdir: dir)
    raise "#{name}: metrics failed\n#{output}" unless status.success?
    summary = File.read("#{dir}/summary")
    raise "#{name}: missing usage result\n#{summary}" unless summary.include?(expected)
    raise "Metrics artifact differs from summary" unless File.read("#{dir}/metrics-perspective-review.md") == summary
    if name == "recorded accounting shape"
      raise "Usage counters missing or double-counted" unless summary.include?("| mai-code-2-flash | 32 | 760920 | 681984 | 6377 | 3249 |")
      raise "API time missing" unless summary.include?("115.474")
      raise "Tool failures missing" unless summary.include?("Tool calls completed: 2; failed: 1.")
      raise "Permission denials missing" unless summary.include?("Permission denials: 1.")
      raise "Failed validation hidden" unless summary.include?("session verification: `failure`")
    end
  end
  puts "PASS metrics #{name}"
end

[[false, false], [true, false], [false, true]].each do |workflow_token, source_candidate|
  Dir.mktmpdir("improvers-candidates-test") do |dir|
    workspace = "#{dir}/repo"
    FileUtils.mkdir_p(["#{workspace}/.github/workflows", "#{dir}/bin"])
    system("git", "init", "-q", workspace, exception: true)
    File.write("#{workspace}/.github/workflows/ci.yml", "# yamllint disable-line rule:truthy\non: push\n")
    File.write("#{workspace}/main.py", "import os  # noqa\n") if source_candidate
    _, status = Open3.capture2e("git", "add", ".", chdir: workspace)
    raise "Candidate fixture setup failed" unless status.success?
    File.write("#{dir}/bin/gh", "#!/bin/sh\necho 0\n")
    FileUtils.chmod(0755, "#{dir}/bin/gh")
    env = {
      "PATH" => "#{dir}/bin:#{ENV.fetch('PATH')}", "TASK_ID" => "remove-ignored-rules",
      "BRANCH" => "test", "ALLOW_WORKFLOW_EDITS" => workflow_token.to_s,
      "RUNNER_TEMP" => dir, "GITHUB_OUTPUT" => "#{dir}/output", "GITHUB_STEP_SUMMARY" => "#{dir}/summary"
    }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", script, chdir: workspace)
    raise "Candidate discovery failed\n#{output}" unless status.success?
    evidence = File.read("#{workspace}/.improvers-evidence.txt")
    candidates = evidence.lines.reject { |line| line.start_with?("Do not modify") }.join
    raise "Workflow candidate authorization mismatch" unless candidates.include?(".github/workflows/ci.yml") == workflow_token
    raise "Source suppression was lost" if source_candidate && !candidates.include?("main.py")
    raise "Workflow-only run must skip without authorization" unless File.read("#{dir}/output").end_with?("run=#{workflow_token || source_candidate}\n")
  end
end
puts "PASS workflow candidate authorization and source fallback"

publisher = review_steps.find { |step| step["name"] == "Publish perspective review" }.fetch("run")
[[false, "create"], [true, "edit"], [false, "failure"], [false, "invalid-report"]].each do |existing, operation|
  Dir.mktmpdir("review-publish-test") do |dir|
    File.write("#{dir}/copilot-result.md", operation == "invalid-report" ? "Stopped" : report)
    File.write("#{dir}/gh", <<~'SH')
      #!/bin/bash
      set -eu
      printf '%s\n' "$*" >> "$RUNNER_TEMP/calls"
      if [ "$FAIL_GH" = true ]; then exit 1; fi
      if [ "$1 $2" = "issue list" ] && [ "$EXISTING" = true ]; then echo 42; fi
    SH
    FileUtils.chmod(0755, "#{dir}/gh")
    env = {
      "PATH" => "#{dir}:#{ENV.fetch('PATH')}", "RUNNER_TEMP" => dir,
      "EXISTING" => existing.to_s, "FAIL_GH" => (operation == "failure").to_s
    }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", publisher)
    expected_success = %w[create edit].include?(operation)
    raise "#{operation}: unexpected publication status\n#{output}" unless status.success? == expected_success
    if expected_success
      raise "Wrong issue operation" unless File.read("#{dir}/calls").include?("issue #{operation}")
    elsif operation == "invalid-report"
      raise "Invalid report reached GitHub" if File.exist?("#{dir}/calls")
    end
  end
  puts "PASS review publication #{operation}"
end
raise "Shared wrapper must restrict paths and URLs" unless wrapper_config.fetch("allow-all-paths") == false && wrapper_config.fetch("allow-all-urls") == false
raise "Shared wrapper URL allowlist missing" unless wrapper_config.fetch("allowed-urls") == "api.github.com,github.com"

updater_script = File.read(File.expand_path("update_versions.sh", __dir__))
raise "Insecure Go installer remains" if updater_script.include?("http://bit.ly/install_pkg")
raise "Go installer must verify the official checksum" unless updater_script.include?("sha256sum --check")
raise "gh-updater must be pinned to a commit" unless updater_script.match?(/gh-updater\.git@[0-9a-f]{40}/)

release_workflow = YAML.load_file(File.expand_path("../.github/workflows/release.yml", __dir__))
release_events = release_workflow.fetch("on") { release_workflow.fetch(true) }
raise "Release dispatch inputs must remain empty" unless release_events.fetch("workflow_dispatch") == {}
raise "Release workflow must retain its publish input" unless release_events.dig("workflow_call", "inputs", "publish",
                                                                                 "type") == "boolean"

release_jobs = release_workflow.fetch("jobs")
raise "Changelog generation must be read-only" unless release_jobs.fetch("prepare").fetch("permissions") == { "contents" => "read" }
raise "Release proposal must use pull request permissions" unless release_jobs.fetch("propose").fetch("permissions") == {
  "contents" => "write", "pull-requests" => "write"
}
raise "Release publication should not create pull requests" unless release_jobs.fetch("publish").fetch("permissions") == { "contents" => "write" }

prepare_script = release_jobs.fetch("prepare").fetch("steps").find { |step|
  step["name"] == "Generate changelog"
}.fetch("run")
raise "ai-changelog must be pinned to a commit" unless prepare_script.match?(/ai-changelog\.git@[0-9a-f]{40}/)

publish_entrypoint = YAML.load_file(File.expand_path("../.github/workflows/publish-release.yml", __dir__))
publish_events = publish_entrypoint.fetch("on") { publish_entrypoint.fetch(true) }
raise "Release publication dispatch inputs must remain empty" unless publish_events.fetch("workflow_dispatch") == {}
raise "Manual release publication must call the reviewed-release workflow" unless publish_entrypoint.dig("jobs",
                                                                                                         "publish", "uses") == "./.github/workflows/release.yml" && publish_entrypoint.dig("jobs", "publish", "with",
                                                                                                                                                                                           "publish") == true
raise "Release preparation must not push tags" if release_jobs.fetch("propose").fetch("steps").any? { |step|
  step.fetch("run", "").include?("--follow-tags")
}

zizmor_policy = YAML.load_file(File.expand_path("../zizmor.yaml", __dir__))
raise "Every action must require hash pins" unless zizmor_policy.dig("rules", "unpinned-uses", "config",
                                                                     "policies") == { "*" => "hash-pin" }

puts "PASS Graphify configuration, all agent allowlists, and stale caller rejection"

def check_case(script, name, task: "reduce-tech-debt", env: {}, files: {}, eligible: true, success: true)
  Dir.mktmpdir("improvers-test") do |dir|
    FileUtils.mkdir_p("#{dir}/.git/info")
    FileUtils.mkdir_p("#{dir}/bin")
    mock = <<~'SH'
      #!/bin/bash
      set -eu
      case "$(basename "$0")" in
        gh)
          if [ "${GH_FAIL:-0}" = 1 ]; then exit 1; fi
          echo "${PR_COUNT:-0}"
          ;;
        git)
          case "$1 ${2:-}" in
            "ls-files --error-unmatch") exit 1 ;;
            "ls-files "*)
              if [ "$#" = 1 ]; then
                for ((i=0; i<1000; i++)); do echo "file-$i.go"; done
              fi
              ;;
            *)
              if [ "${GREP_STATUS:-1}" = 0 ]; then echo 'main.go:1://nolint'; fi
              exit "${GREP_STATUS:-1}"
              ;;
          esac
          ;;
        go)
          if [ "$1" = test ]; then
            if [ "${GO_FAIL:-0}" = 1 ]; then echo 'test failure'; exit 1; fi
            for arg in "$@"; do
              case "$arg" in -coverprofile=*) printf 'mode: set\n' > "${arg#*=}" ;; esac
            done
          else
            printf 'main.go:1: foo %s\n' "${GO_COVERAGE:-0.0%}"
            echo 'total: (statements) 100.0%'
          fi
          ;;
      esac
    SH
    File.write("#{dir}/bin/mock", mock)
    FileUtils.chmod(0755, "#{dir}/bin/mock")
    %w[gh git go].each { |name| File.symlink("mock", "#{dir}/bin/#{name}") }
    files.each { |path, content| File.write("#{dir}/#{path}", content) }
    base_env = {
      "PATH" => "#{dir}/bin:#{ENV.fetch('PATH')}",
      "TASK_ID" => task,
      "BRANCH" => "test-improvement",
      "COVERAGE_COMMAND" => "",
      "COVERAGE_REPORT" => "coverage.out",
      "ALLOW_WORKFLOW_EDITS" => "false",
      "RUNNER_TEMP" => dir,
      "GITHUB_OUTPUT" => "#{dir}/output",
      "GITHUB_STEP_SUMMARY" => "#{dir}/summary"
    }
    output, status = Open3.capture2e(base_env.merge(env), "bash", "-e", "-o", "pipefail", "-c", script, chdir: dir)
    raise "#{name}: unexpected status\n#{output}" unless status.success? == success

    expected = eligible ? "run=true\n" : "run=false\n"
    raise "#{name}: incorrect eligibility" unless File.read("#{dir}/output").end_with?(expected)

    evidence = "#{dir}/.improvers-evidence.txt"
    if eligible
      raise "#{name}: missing evidence" unless File.size?(evidence)
      raise "#{name}: unbounded evidence" unless File.readlines(evidence).length <= 168

      if task == "improve-code-coverage"
        raise "#{name}: unbounded report line" unless File.readlines(evidence).all? { |line| line.chomp.length <= 500 }
      end
    end
    puts "PASS #{name}"
  end
end

check_case(script, "bounded file inventory")
check_case(script, "existing PR skips agent", env: { "PR_COUNT" => "1" }, eligible: false)
check_case(script, "PR lookup failure fails job", env: { "GH_FAIL" => "1" }, eligible: false, success: false)
check_case(script, "no suppressions skips agent", task: "remove-ignored-rules", eligible: false)
check_case(script, "suppression evidence", task: "remove-ignored-rules", env: { "GREP_STATUS" => "0" })
check_case(script, "suppression discovery error", task: "remove-ignored-rules", env: { "GREP_STATUS" => "2" },
                                                  eligible: false, success: false)
check_case(script, "missing coverage skips agent", task: "improve-code-coverage", eligible: false)
check_case(script, "Go coverage evidence", task: "improve-code-coverage", files: { "go.mod" => "module example\n" })
check_case(script, "full Go coverage skips agent", task: "improve-code-coverage",
                                                   files: { "go.mod" => "module example\n" }, env: { "GO_COVERAGE" => "100.0%" }, eligible: false)
check_case(script, "Go test failure fails job", task: "improve-code-coverage",
                                                files: { "go.mod" => "module example\n" }, env: { "GO_FAIL" => "1" }, eligible: false, success: false)
check_case(script, "custom coverage command", task: "improve-code-coverage",
                                              env: { "COVERAGE_COMMAND" => "printf 'uncovered function\\n' > coverage.out" })
check_case(script, "bounded existing coverage report", task: "improve-code-coverage",
                                                       files: { "coverage.out" => ("x" * 1000 + "\n") * 200 })
check_case(script, "custom coverage failure", task: "improve-code-coverage", env: { "COVERAGE_COMMAND" => "exit 1" },
                                              eligible: false, success: false)
check_case(script, "missing generated report fails job", task: "improve-code-coverage",
                                                         env: { "COVERAGE_COMMAND" => "true" }, eligible: false, success: false)
