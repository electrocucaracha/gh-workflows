# frozen_string_literal: true

# SPDX-license-identifier: Apache-2.0
require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

workflow = YAML.safe_load(File.read(File.expand_path("../.github/workflows/improvers.yml", __dir__)), aliases: true)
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
history_policy = agent.fetch("env").fetch("HISTORY_POLICY")
%w[
  .improvers-context/memory/context.md
  .improvers-context/index.json
  .improvers-context/related-work.json
].each do |path|
  raise "History policy must require reading #{path}" unless history_policy.include?(path)
end
unless history_policy.include?("Before inspecting any candidate file or selecting a change") &&
       history_policy.include?("the verifier checks the actual reads")
  raise "History reads must be mandatory before candidate inspection"
end
raise "Coding history lookup must have read-only issue permissions" unless job.fetch("permissions").fetch("issues") == "read"
raise "Coding token expiration check missing" unless steps.any? { |step|
  step.fetch("name", "") == "Validate Copilot token expiration"
}
raise "Review job must not have write access to code or pull requests" unless review_job.fetch("permissions") == {
  "contents" => "read", "issues" => "write", "pull-requests" => "read"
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
                                      "GITHUB_OUTPUT" => "#{dir}/output")
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", approvals.fetch("run"),
                                    chdir: workspace)
    raise "#{name}: command approval setup failed\n#{output}" unless status.success?
    raise "#{name}: session output missing or invalid" unless File.read("#{dir}/output").match?(/\Asession_id=[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\n\z/)
    raise "#{name}: CLI must use session output" unless cli.dig("with", "session-id") == "${{ steps.approvals.outputs.session_id }}"
    raise "#{name}: session must not use the global environment" if approvals.fetch("run").include?("GITHUB_ENV")

    permissions = JSON.parse(File.read("#{home}/.copilot/permissions-config.json"))
    locations = {
      root => {
        "tool_approvals" => [
          { "kind" => "commands", "commandIdentifiers" => commands }, { "kind" => "read" }, { "kind" => "write" }
        ] + %w[query_graph get_node get_neighbors shortest_path].map { |tool|
          { "kind" => "mcp", "serverName" => "graphify", "toolName" => tool }
        }
      }
    }
    locations[File.dirname(root)] = { "tool_approvals" => [{ "kind" => "read" }] } if name == "Coding workflow"
    expected = { "locations" => locations }
    raise "#{name}: command approvals changed or escaped runner read scope" unless permissions == expected
  end
  puts "PASS #{name} workspace-scoped command approvals"
end
review_approvals = review_steps.find { |step| step["name"] == "Configure Copilot read-only approvals" }
Dir.mktmpdir("review-approvals-test") do |dir|
  system("git", "init", "-q", dir, exception: true)
  env = { "HOME" => "#{dir}/home with spaces", "GITHUB_WORKSPACE" => dir, "GITHUB_OUTPUT" => "#{dir}/output" }
  output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", review_approvals.fetch("run"), chdir: dir)
  raise "Read-only approvals failed\n#{output}" unless status.success?

  locations = JSON.parse(File.read("#{env.fetch('HOME')}/.copilot/permissions-config.json")).fetch("locations")
  root = File.realpath(dir)
  approvals = locations.dig(root, "tool_approvals")
  parent_approvals = locations.dig(File.dirname(root), "tool_approvals")
  expected = [{ "kind" => "read" }] + %w[query_graph get_node get_neighbors shortest_path].map { |tool|
    { "kind" => "mcp", "serverName" => "graphify", "toolName" => tool }
  }
  raise "Reviewer permissions must approve reads and navigation only" unless approvals == expected &&
                                                                            parent_approvals == [{ "kind" => "read" }]
end

verification = steps.find { |step| step["name"] == "Verify Copilot tool execution" }.fetch("run")
[review_steps, wrapper.fetch("runs").fetch("steps")].each do |session_steps|
  raise "Session verification must stay consistent" unless session_steps.find { |step|
    step["name"] == "Verify Copilot tool execution"
  }.fetch("run") == verification
end
[steps, review_steps, wrapper.fetch("runs").fetch("steps")].each do |session_steps|
  verifier = session_steps.find { |step| step["name"] == "Verify Copilot tool execution" }
  raise "Verifier must use session output" unless verifier.dig("env", "COPILOT_SESSION_ID") == "${{ steps.approvals.outputs.session_id }}"
end
report = "## Persona\nJunior Developer\n## Findings\nNo safe improvement found.\n## Recommendations\nNone.\n## Historical context\nThe original fix remains justified.\n## Out of Scope\nOther areas.\n"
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
history_reads = %w[index.json related-work.json files/0.json].flat_map do |path|
  [
    { type: "tool.execution_start", data: {
      toolCallId: path, toolName: "view", arguments: { path: ".improvers-context/#{path}" }
    } },
    { type: "tool.execution_complete", data: { toolCallId: path, success: true } }
  ]
end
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
  "missing trace" => [nil, false],
  "history read and reported" => [calls + history_reads + [final], true, true],
  "claimed history without reads" => [calls + [final], false, true],
  "history index without file context" => [calls + history_reads[0...-2] + [final], false, true],
  "history omitted from report" => [calls + history_reads + [
    { type: "assistant.message", data: { content: report.sub("## Historical context", "## Context") } }
  ], false, true]
}.each do |name, (events, success, history_required)|
  Dir.mktmpdir("copilot-session-test") do |dir|
    session = "#{dir}/.copilot/session-state/test-session"
    FileUtils.mkdir_p(session)
    File.write("#{session}/events.jsonl", events.map { |event| JSON.generate(event) }.join("\n")) if events
    env = { "HOME" => dir, "COPILOT_SESSION_ID" => "test-session", "RUNNER_TEMP" => dir }
    if history_required
      FileUtils.mkdir_p("#{dir}/.improvers-context")
      File.write("#{dir}/.improvers-context/index.json", JSON.generate(files: [{ context_file: "files/0.json" }]))
      env["HISTORY_CONTEXT"] = ".improvers-context"
    end
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", verification, chdir: dir)
    raise "#{name}: unexpected verification result\n#{output}" unless status.success? == success
    raise "Final report changed" if success && File.read("#{dir}/copilot-result.md") != "#{report}\n"
  end
  puts "PASS #{name}"
end

history_step = steps.find { |step| step["name"] == "Prepare history and related-work evidence" }
raise "History must be prepared before Copilot" unless steps.index(history_step) < steps.index(agent)
raise "History lookups must skip ineligible tasks" unless history_step.fetch("if") == "steps.evidence.outputs.run == 'true'"
raise "Review history preparation differs" unless review_steps.find { |step|
  step["name"] == history_step.fetch("name")
}.fetch("run") == history_step.fetch("run")
%w[history line-window github-failure budget].each do |scenario|
  Dir.mktmpdir("improver-history-test") do |dir|
    git = lambda do |*args|
      output, status = Open3.capture2e("git", *args, chdir: dir)
      raise "History fixture failed: #{output}" unless status.success?

      output.strip
    end
    git.call("init", "-q")
    git.call("config", "user.name", "Test")
    git.call("config", "user.email", "test@example.invalid")
    names = ["source with spaces.txt"] + (1..8).map { |i| "source-#{i}.txt" }
    names.each { |name| File.write("#{dir}/#{name}", (1..220).map { |i| "Intentional behavior #{i}\n" }.join) }
    git.call("add", ".")
    git.call("commit", "-qm", "Fix #42: preserve the intentional exception")
    original = git.call("rev-parse", "HEAD")
    if scenario == "budget"
      13.times do |i|
        lines = File.readlines("#{dir}/#{names.first}")
        lines[i] = "Previously fixed behavior #{i}\n"
        File.write("#{dir}/#{names.first}", lines.join)
        git.call("add", names.first)
        git.call("commit", "-qm", "Explain fix #{i}")
      end
    end
    evidence_names = names.dup
    evidence_names[0] += ":210: uncovered behavior" if scenario == "line-window"
    File.write("#{dir}/.improvers-evidence.txt", evidence_names.join("\n") + "\n")
    FileUtils.mkdir_p("#{dir}/bin")
    File.write("#{dir}/bin/gh", <<~'RUBY')
      #!/usr/bin/env ruby
      require "json"
      abort "GitHub lookup unavailable" if ENV["FAIL_GH"] == "true"
      File.open("#{ENV.fetch('RUNNER_TEMP')}/requests", "a") { |f| f.puts ARGV.join(" ") }
      if ARGV.first == "api"
        abort "History API must be read-only" unless ARGV[1, 2] == ["--method", "GET"]
        record = { number: 42, title: "Keep intentional behavior", state: "closed",
                   body: "Original rationale", html_url: "https://github.com/acme/demo/issues/42" }
        case ARGV.last
        when %r{/commits/[0-9a-f]{40}/pulls\?per_page=2$}
          puts JSON.generate([record.merge(number: 11, body: "Fixes #42", merged_at: "2026-01-01",
                                           html_url: "https://github.com/acme/demo/pull/11")])
        when %r{/issues/42$}
          puts JSON.generate(record)
        else
          abort "Unexpected history API request"
        end
      elsif ARGV[1] == "list"
        abort "History must include closed work" unless ARGV.include?("all")
        puts "[]"
      else
        abort "Unexpected GitHub command"
      end
    RUBY
    FileUtils.chmod(0755, "#{dir}/bin/gh")
    env = { "PATH" => "#{dir}/bin:#{ENV.fetch('PATH')}", "GH_REPO" => "acme/demo",
            "RUNNER_TEMP" => dir, "FAIL_GH" => (scenario == "github-failure").to_s }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", history_step.fetch("run"), chdir: dir)
    if scenario == "github-failure"
      raise "GitHub history failures must not silently become empty context" if status.success? || !output.include?("GitHub lookup unavailable")
      next
    end
    raise "History preparation failed: #{output}" unless status.success?

    index = JSON.parse(File.read("#{dir}/.improvers-context/index.json"))
    raise "History file budget exceeded" unless index.fetch("files").length == 8
    entry = index.fetch("files").find { |file| file.fetch("path") == names.first }
    context = JSON.parse(File.read("#{dir}/.improvers-context/#{entry.fetch('context_file')}"))
    expected_lines = scenario == "line-window" ? [170, 220] : [1, 200]
    raise "Blame scope missing or unbounded" unless context.fetch("blame_lines") == expected_lines
    raise "Blame origins missing" unless [context.fetch("blame").first.fetch("start"),
                                         context.fetch("blame").last.fetch("end")] == expected_lines
    if scenario != "budget"
      commit = context.fetch("history").find { |record| record.fetch("sha") == original }
      raise "Original rationale missing" unless commit && commit.fetch("message").include?("preserve the intentional exception")
      raise "Truncated patches must be explicit" unless commit.fetch("patch_truncated")
      raise "Merged fix was lost" unless commit.fetch("pull_requests").first.fetch("merged_at") == "2026-01-01"
    else
      raise "Incomplete history must be explicit" if context.fetch("missing_commits").empty?
    end
    related = JSON.parse(File.read("#{dir}/.improvers-context/related-work.json"))
    raise "Linked closed issue missing" unless related.fetch("referenced").first.fetch("state") == "closed"
    requests = File.readlines("#{dir}/requests")
    raise "Commit lookup budget exceeded" if requests.count { |line| line.include?("/commits/") } > 12
    raise "Generated history escaped Git exclusion" unless git.call("status", "--porcelain", "--untracked-files=all", "--", ".improvers-context").empty?
  end
  puts "PASS CI history #{scenario}"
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
    FileUtils.mkdir_p("#{workspace}/.improvers-context")
    File.write("#{workspace}/.improvers-context/index.json", "{}")
    FileUtils.mkdir_p("#{workspace}/.improvers-context/memory")
    File.write("#{workspace}/.improvers-context/memory/context.md", "Prior Engram learning\n")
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
      raise "Generated files committed" if git.call("ls-tree", "-r", "--name-only", "HEAD").match?(/graphify-out|improvers-evidence|improvers-context|coverage\.out/)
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
raise "Coding and review usage collection must match" unless metrics == review_metrics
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
  { type: "tool.execution_start", data: { toolCallId: "g1", mcpServerName: "graphify", mcpToolName: "query_graph" } },
  { type: "tool.execution_complete", data: { toolCallId: "g1", success: true, result: { content: "x" * 120 } } },
  { type: "tool.execution_start", data: { toolCallId: "g2", mcpServerName: "graphify", mcpToolName: "query_graph" } },
  { type: "tool.execution_complete", data: { toolCallId: "g2", success: false, result: { content: "No match" } } },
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
    FileUtils.mkdir_p("#{dir}/graphify-out")
    File.write("#{dir}/graphify-out/graph.json", JSON.generate(
      nodes: [{ id: "a", community: 0 }, { id: "b", community: 1 }], links: [{ source: "a", target: "b" }]
    ))
    env = {
      "HOME" => dir, "COPILOT_SESSION_ID" => "test", "GITHUB_STEP_SUMMARY" => "#{dir}/summary",
      "METRICS_NAME" => "Test task", "MODEL" => "mai-code-2-flash", "AGENT_RAN" => ran.to_s,
      "METRICS_FILE" => "metrics-perspective-review.md",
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
      raise "Session checks table missing" unless summary.include?("| Check | Count |")
      raise "Completed tool count missing" unless summary.include?("| Tool calls completed | 4 |")
      raise "Failed tool count missing" unless summary.include?("| Tool calls failed | 2 |")
      raise "Graphify tool metrics missing" unless summary.include?("| query_graph | 2 | 1 | 128 |")
      raise "Graph size missing" unless summary.include?("Graph: 2 nodes, 1 edges, 2 communities.")
      raise "Permission denial count missing" unless summary.include?("| Permission denials | 1 |")
      raise "Failed validation hidden" unless summary.include?("session verification: `failure`")
    end
    if name == "zero credits"
      ["Tool calls completed", "Tool calls failed", "Permission denials"].each do |check|
        raise "Zero session check missing: #{check}" unless summary.include?("| #{check} | 0 |")
      end
      raise "Zero Graphify usage missing" unless summary.include?("| none | 0 | 0 | 0 |")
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

memory_steps = workflow.fetch("jobs").fetch("prepare-memory").fetch("steps")
restore_memory = memory_steps.find { |step| step["name"] == "Restore latest trusted memory" }.fetch("run")
%w[empty expired trusted untrusted corrupt download-failure api-failure].each do |scenario|
  Dir.mktmpdir("engram-restore-test") do |dir|
    current = { id: 100, workflow_id: 7 }
    trusted = {
      id: 90, workflow_id: 7, head_branch: "main", head_repository: { full_name: "test/repo" },
      event: "schedule", status: "completed"
    }
    artifact = { id: 1, expired: scenario == "expired", workflow_run: { id: 90 } }
    artifacts = scenario == "empty" ? [] : [artifact]
    responses = {
      "repos/test/repo/actions/runs/100" => current,
      "repos/test/repo/actions/runs/90" => trusted,
      "repos/test/repo/actions/artifacts?name=improvers-engram-memory&per_page=100" => { artifacts: artifacts }
    }
    if %w[trusted untrusted].include?(scenario)
      # Newer snapshots from a different branch, workflow, fork or event must never be restored.
      [
        { head_branch: "feature" }, { workflow_id: 8 },
        { head_repository: { full_name: "other/repo" } }, { event: "pull_request" },
        { status: "in_progress" }
      ].each_with_index do |changes, index|
        id = 91 + index
        artifacts.unshift({ id: index + 2, expired: false, workflow_run: { id: id } })
        responses["repos/test/repo/actions/runs/#{id}"] = trusted.merge(changes).merge(id: id)
      end
      artifacts.delete(artifact) if scenario == "untrusted"
    end
    File.write("#{dir}/gh", <<~'RUBY')
      #!/usr/bin/env ruby
      require "json"
      exit 1 if ENV["SCENARIO"] == "api-failure"
      if ARGV[0] == "api"
        puts JSON.generate(JSON.parse(ENV.fetch("RESPONSES")).fetch(ARGV[1]))
      else
        abort "Untrusted snapshot selected" unless ARGV[0..2] == ["run", "download", "90"]
        exit 1 if ENV["SCENARIO"] == "download-failure"
        File.write(File.join(ARGV.last, "memory.json"), '{"observations":[]}') unless ENV["SCENARIO"] == "corrupt"
      end
    RUBY
    FileUtils.chmod(0755, "#{dir}/gh")
    env = {
      "PATH" => "#{dir}:#{ENV.fetch('PATH')}", "RUNNER_TEMP" => dir, "GH_REPO" => "test/repo",
      "GITHUB_RUN_ID" => "100", "DEFAULT_BRANCH" => "main", "RESPONSES" => JSON.generate(responses),
      "SCENARIO" => scenario
    }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", restore_memory)
    raise "#{scenario}: unexpected restore result\n#{output}" unless status.success? == !%w[corrupt download-failure api-failure].include?(scenario)
    if %w[empty expired untrusted].include?(scenario)
      raise "#{scenario}: missing fresh-memory notice" unless output.include?("::notice::No retained trusted")
    elsif scenario == "trusted"
      raise "Trusted snapshot not restored" unless File.exist?("#{dir}/engram-memory/memory.json")
    end
  end
  puts "PASS Engram restore #{scenario}"
end

proposal_step = steps.find { |step| step["name"] == "Prepare Engram memory proposal" }
raise "Review must use the same memory capture contract" unless review_steps.find { |step|
  step["name"] == "Prepare Engram memory proposal"
}.fetch("run") == proposal_step.fetch("run")
{
  "learning" => ["A validated learning.", true, true],
  "case-insensitive heading" => ["A validated learning.", true, true, "Learnings and Decisions"],
  "no learning" => ["None.", true, true],
  "oversized" => ["x" * 2001, true, false],
  "empty" => ["", true, false],
  "unread memory" => ["A learning.", false, false],
  "missing heading" => [nil, true, false]
}.each do |name, (learning, memory_read, success, heading)|
  Dir.mktmpdir("engram-proposal-test") do |dir|
    FileUtils.mkdir_p("#{dir}/.copilot/session-state/test")
    events = memory_read ? [{ type: "tool.execution_start", data: {
      toolName: "view", arguments: { path: ".improvers-context/memory/context.md" }
    } }] : []
    File.write("#{dir}/.copilot/session-state/test/events.jsonl", events.map { |event| JSON.generate(event) }.join("\n"))
    text = "## Findings\nSomething.\n"
    text += "## #{heading || 'Learnings and decisions'}\n#{learning}\n\n## Out of Scope\nOther code.\n" unless learning.nil?
    File.write("#{dir}/copilot-result.md", text)
    env = { "HOME" => dir, "RUNNER_TEMP" => dir, "COPILOT_SESSION_ID" => "test", "MEMORY_TASK" => "reduce-tech-debt" }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", proposal_step.fetch("run"), chdir: dir)
    raise "#{name}: unexpected memory proposal result\n#{output}" unless status.success? == success
    raise "#{name}: learning changed" if success && File.read("#{dir}/engram-proposals/reduce-tech-debt.txt") != learning
  end
  puts "PASS Engram proposal #{name}"
end

summary_steps = workflow.fetch("jobs").fetch("summarize").fetch("steps")
save_memory = summary_steps.find { |step| step["id"] == "memory" }.fetch("run")
%w[cumulative no-proposals invalid import-failure].each do |scenario|
  Dir.mktmpdir("engram-save-test") do |dir|
    FileUtils.mkdir_p(["#{dir}/engram-memory", "#{dir}/engram-proposals", "#{dir}/engram-bin"])
    snapshot = "#{dir}/engram-memory/memory.json"
    File.write(snapshot, JSON.generate(observations: [{ content: "Previous learning" }]))
    if scenario != "no-proposals"
      File.write("#{dir}/engram-proposals/reduce-tech-debt.txt", scenario == "invalid" ? "x" * 2001 : "New learning")
      File.write("#{dir}/engram-proposals/perspective-review.txt", "Review learning")
      File.write("#{dir}/engram-proposals/improve-code-coverage.txt", "None.")
    end
    File.write("#{dir}/engram-bin/engram", <<~'RUBY')
      #!/usr/bin/env ruby
      require "json"
      store = File.join(ENV.fetch("RUNNER_TEMP"), "store.json")
      case ARGV[0]
      when "import"
        exit 1 if ENV["SCENARIO"] == "import-failure"
        File.write(store, File.read(ARGV[1]))
      when "save"
        abort "Missing project or type" unless ARGV[1..5] == ["--project", "improvers-test-repo", "--type", "learning", "--"]
        data = JSON.parse(File.read(store))
        data.fetch("observations") << { content: ARGV.last }
        File.write(store, JSON.generate(data))
      when "export"
        File.write(ARGV[1], File.read(store))
      else
        abort "Unexpected Engram command"
      end
    RUBY
    FileUtils.chmod(0755, "#{dir}/engram-bin/engram")
    env = {
      "RUNNER_TEMP" => dir, "SCENARIO" => scenario, "GITHUB_REPOSITORY" => "test/repo",
      "GITHUB_SERVER_URL" => "https://github.com", "GITHUB_RUN_ID" => "100", "GITHUB_SHA" => "abc123"
    }
    output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", save_memory)
    success = %w[cumulative no-proposals].include?(scenario)
    raise "#{scenario}: unexpected memory save result\n#{output}" unless status.success? == success
    saved = JSON.parse(File.read(snapshot)).fetch("observations")
    raise "Previous memory was lost" unless saved.first.fetch("content") == "Previous learning"
    if scenario == "cumulative"
      raise "Parallel job learnings were lost or empty learning saved" unless saved.length == 3
      %w[abc123 https://github.com/test/repo/actions/runs/100 untrusted].each do |source|
        raise "Memory provenance missing: #{source}" unless saved.last.fetch("content").downcase.include?(source.downcase)
      end
    end
  end
  puts "PASS Engram save #{scenario}"
end

prepare_context = memory_steps.find { |step| step["name"] == "Prepare read-only memory context" }.fetch("run")
Dir.mktmpdir("engram-context-test") do |dir|
  FileUtils.mkdir_p(["#{dir}/engram-bin", "#{dir}/engram-memory"])
  File.write("#{dir}/engram-bin/engram", <<~'RUBY')
    #!/usr/bin/env ruby
    case ARGV[0]
    when "export" then File.write(ARGV[1], "{}")
    when "context" then puts "x" * 13000
    else abort "Unexpected command"
    end
  RUBY
  FileUtils.chmod(0755, "#{dir}/engram-bin/engram")
  output, status = Open3.capture2e({ "RUNNER_TEMP" => dir }, "bash", "-e", "-o", "pipefail", "-c", prepare_context)
  raise "Bounded context generation failed\n#{output}" unless status.success?
  context = File.read("#{dir}/engram-memory/context.md")
  raise "Memory context must be bounded and mark truncation" unless context.length == 12000 && context.end_with?("[Memory context truncated]\n")
end
puts "PASS bounded Engram context"

if ENV["ENGRAM_TEST_BINARY"]
  Dir.mktmpdir("engram-lifecycle-test") do |dir|
    FileUtils.mkdir_p(["#{dir}/engram-bin", "#{dir}/engram-memory", "#{dir}/engram-proposals"])
    FileUtils.cp(ENV.fetch("ENGRAM_TEST_BINARY"), "#{dir}/engram-bin/engram")
    env = {
      "RUNNER_TEMP" => dir, "GITHUB_REPOSITORY" => "test/repo",
      "GITHUB_SERVER_URL" => "https://github.com", "GITHUB_SHA" => "abc123"
    }
    2.times do |round|
      env["GITHUB_RUN_ID"] = (100 + round).to_s
      env["ENGRAM_DATA_DIR"] = "#{dir}/prepare-#{round}"
      output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", prepare_context, chdir: dir)
      raise "Actual Engram prepare failed\n#{output}" unless status.success?
      context = File.read("#{dir}/engram-memory/context.md")
      raise "Previous run learning is not visible" if round == 1 && !context.include?("Learning from run 0")

      File.write("#{dir}/engram-proposals/reduce-tech-debt.txt", "Learning from run #{round}: preserve the constraint.")
      env["ENGRAM_DATA_DIR"] = "#{dir}/save-#{round}"
      output, status = Open3.capture2e(env, "bash", "-e", "-o", "pipefail", "-c", save_memory, chdir: dir)
      raise "Actual Engram save failed\n#{output}" unless status.success?
      data = JSON.parse(File.read("#{dir}/engram-memory/memory.json"))
      raise "Cumulative memory was lost" unless data.fetch("observations").length == round + 1
      raise "Raw prompts must not be captured" unless (data["prompts"] || []).empty?
    end
  end
  puts "PASS actual Engram two-run import/context/save/export lifecycle"
end
