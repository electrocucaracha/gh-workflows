<!-- Markdownlint-disable MD024 -->

# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [17.1.0] - 2026-12-16

### Added

- Enabled improved visibility into the workflow's performance and efficiency by tracking and displaying graph metrics and totals, including graph size, per-tool Graphify calls, failures, and result size, and totals for credits, tokens, and tool calls. [ad571216](https://github.com/electrocucaracha/gh-workflows/commit/ad571216e99a068ae497da2d3c18da047a170e02)

## [17.0.0] - 2026-12-16

### Removed

- The pre-commit hook now dynamically determines its language version from the hook itself, eliminating the need for a specific Python interpreter version. [e087be7e](https://github.com/electrocucaracha/gh-workflows/commit/e087be7e4eca617aed38324a611815bd038c394c)

## [16.0.1] - 2026-12-16

### Changed

- Enforces mandatory history reads as a precondition for candidate file inspection and change selection, ensuring compliance by verifying actual tool calls and stopping on missing or unreadable required files. [7c783090](https://github.com/electrocucaracha/gh-workflows/commit/7c783090b7800417c43ed1406cea4ac03b408f58)

## [16.0.0] - 2026-12-16

### Removed

- Simplified the Improvers workflow by removing the unused actions read permission, reducing its privileges and blast radius to only what it actually uses. [956aba63](https://github.com/electrocucaracha/gh-workflows/commit/956aba63ab3a42271da15b06dbdf699108fae2e1)

## [15.2.3] - 2026-12-16

### Changed

- Updated the Graphify setup action in the improvers workflow to use version 15.2.1, pinned the shellcheck hook's language version to python3.11, and bumped the ai-prepare-commit-msg hook to version 20.19.0, while maintaining consistent repository map generation without introducing breaking behavior. [f0799c63](https://github.com/electrocucaracha/gh-workflows/commit/f0799c6397ce4128ab61ab1d93947afd9e14caba)

## [15.2.2] - 2026-12-16

### Changed

- Simplified permission management for the Improvers workflow by enabling read access to actions at the workflow level, eliminating the need for individual job-level declarations. [662ab10c](https://github.com/electrocucaracha/gh-workflows/commit/662ab10c098ca096be3c8f7a8d69206452234760)

## [15.2.1] - 2026-12-16

### Changed

- Optimized the format of the CI workflow publishing changes entry in the changelog to make it more readable by splitting long lines at clause boundaries without affecting breaking behavior, API or CLI contract, security, or config schema. [2ed2bd06](https://github.com/electrocucaracha/gh-workflows/commit/2ed2bd06b4bfa12c94935252e2b001752fa50003)

## [15.2.0] - 2026-12-16

### Added

- Enabled Copilot to provide more accurate and relevant suggestions by incorporating a history and related-work evidence context into the job workflow. [46e058d7](https://github.com/electrocucaracha/gh-workflows/commit/46e058d724f9835c02799e6550164de3d8dd5fbb)

## [15.1.1] - 2026-12-16

### Changed

- Updated the version history in the CHANGELOG.md file to accurately reflect the shipped releases, including the addition of missing entries for 14.2.0, 15.0.0, and 15.1.0, and the reordering of existing entries for consistency. [82b70c12](https://github.com/electrocucaracha/gh-workflows/commit/82b70c12eeb5a216a8a10ba6cbc6a67a5d1697aa)

## [15.1.0] - 2026-12-16

### Added

- Optimized the CI workflow to publish validated changes without requiring Copilot to approve Git publication commands, now allowing agents to use native Git, GitHub CLI, and Make commands,
  while also excluding workflow files from suppression candidates by default unless a repository token with write access is provided,
  and now including detailed metrics summaries for per-model API calls and usage. [a9fb70a6](https://github.com/electrocucaracha/gh-workflows/commit/a9fb70a688cdb125246854722a2989b1591900da)

## [15.0.0] - 2026-12-15

### Removed

- Enabled native Git, GitHub CLI, and Make commands for Copilot agent approvals, and disabled the built-in GitHub MCP due to a remote transport header mismatch, resulting in reviewers returning a report instead of publishing an issue. [fb685026](https://github.com/electrocucaracha/gh-workflows/commit/fb68502676e381616d2f5d6ceef9b25eb3e8e2f9)

## [14.2.0] - 2026-12-15

### Added

- Release notes for versions 14.1.0 through 14.1.8 were missing from the version history, so this change backfills them to keep the documented record aligned with what actually shipped between the 14.0.0 release and the current patch series. [125ff685](https://github.com/electrocucaracha/gh-workflows/commit/125ff6855e56f6d1b7f4d0c768b816947b6eca2b)

## [14.1.8] - 2026-12-15

### Changed

- Two externally pinned tooling dependencies were refreshed to newer upstream releases, keeping the release pipeline and local commit workflow aligned with maintained tooling. [d58dbbd0](https://github.com/electrocucaracha/gh-workflows/commit/d58dbbd0add9fdcc212e33baa3e4d35dbbbc7fb6)

## [14.1.7] - 2026-12-15

### Changed

- The reusable improvers workflow now defaults to the lower-cost MAI Code 2 Flash model, pinned to Copilot CLI 1.0.114, so calling jobs get cheaper runs without changing their own configuration. [675e1090](https://github.com/electrocucaracha/gh-workflows/commit/675e10901d05e9048b4d2be3d4b33bbacf85b5a9)

## [14.1.6] - 2026-12-04

### Changed

- Updated the versions of the uv and Ollama setup actions to v10.4.2 and v2.1.22 respectively, ensuring users have access to the latest features and bugfixes without introducing any breaking behavior or migration requirements. [0d2d3209](https://github.com/electrocucaracha/gh-workflows/commit/0d2d32092365e7aeb82c1bce84ce9dfeb7752a68)

## [14.1.5] - 2026-11-27

### Changed

- Upgraded dependencies to latest versions, including uv v10.4.0, ollama v2.1.21, and markdownlint-cli v0.50.1, and updated the .pre-commit-config.yaml file accordingly. [80945018](https://github.com/electrocucaracha/gh-workflows/commit/80945018003e7ccd6bbc4516d6351d1339fc4049)

## [14.1.4] - 2026-11-27

### Changed

- Updated dependencies to their latest versions, ensuring the project utilizes the most current dependencies. [e6fd29b5](https://github.com/electrocucaracha/gh-workflows/commit/e6fd29b5c2f5c335b558b80cf250f5b2c9cf3c50)

## [14.1.3] - 2026-11-20

### Changed

- Updated versions files to use newer dependencies, specifically actions/setup-go v7.1.0 and setup-rtk v14.1.1, and ai-prepare-commit-msg v20.15.1, affecting workflows for improvers, metrics, and update. [33181ded](https://github.com/electrocucaracha/gh-workflows/commit/33181ded01936a90d3a912b53439821dfab439dc)

## [14.1.2] - 2026-11-20

### Changed

- Updated dependencies to improve stability and security. [e92e7ab4](https://github.com/electrocucaracha/gh-workflows/commit/e92e7ab400d920774b61dc7b10bb70d147618767)

## [14.1.1] - 2026-11-16

### Changed

- Centralized Copilot command approvals with a declarative approval system, eliminating the risk of accidental tool overexposure and reducing the complexity of command restrictions. [71e4e96b](https://github.com/electrocucaracha/gh-workflows/commit/71e4e96b50b203c2b8e7d680859c5c3136d8acc3)

## [14.1.0] - 2026-11-16

### Added

- Enabled comprehensive release notes for versions 13.4.0 through 14.0.0, detailing improvements in failure reporting, enhanced documentation, simplified workflows, and hardened sensitive data handling, with no breaking changes or migration requirements. [042be7b9](https://github.com/electrocucaracha/gh-workflows/commit/042be7b9a31d04498dfe486871c59716b2d8119d)

## [14.0.0] - 2026-11-16

### Removed

- Eliminated the requirement for specifying the unused COPILOT_TOKEN secret in the linter workflow inputs, allowing existing workflows to remain unchanged. [ca01943b](https://github.com/electrocucaracha/gh-workflows/commit/ca01943b40c57290e2f3ec4179f4abcfb18090c3)

## [13.4.5] - 2026-11-16

### Changed

- Hardened the workflow to securely store sensitive data by retrieving the Copilot token expiration from secrets instead of workflow variables. [4a5d3be7](https://github.com/electrocucaracha/gh-workflows/commit/4a5d3be725e4a540f0c49e61ff7e501dd53c9546)

## [13.4.4] - 2026-11-14

### Changed

- Improved super-linter failure reporting in GitHub workflows by enabling per-linter log budgets, refactoring section headers, and skipping duplicate reports to enhance clarity and usability of failure diagnostics. [569fd7c0](https://github.com/electrocucaracha/gh-workflows/commit/569fd7c08907d5774529175caa0918b29cc73b1d)

## [13.4.3] - 2026-11-13

### Changed

- Updated dependencies to the latest versions, including setup-rtk and setup-graphify to 13.3.1, setup-ollama to 2.1.19, and ai-prepare-commit-msg to 20.14.1, without introducing any breaking changes or requiring migration. [63fef58a](https://github.com/electrocucaracha/gh-workflows/commit/63fef58a62a86f3829684b9f4b3a1a6d35c0d57a)

## [13.4.2] - 2026-11-13

### Changed

- Optimized GitHub Actions and pre-commit hooks by updating several to their latest versions, ensuring improved reliability and consistency across CI and pre-commit environments. [933762bc](https://github.com/electrocucaracha/gh-workflows/commit/933762bc698feac3921950f48995955371825194)

## [13.4.1] - 2026-11-13

### Changed

- Simplified the manual workflow trigger interface by removing the unused debug input from the workflow_dispatch event. [c176944b](https://github.com/electrocucaracha/gh-workflows/commit/c176944b7c14a060634d926e2879ef11d3da71aa)

## [13.4.0] - 2026-11-06

### Added

- Enhanced the project history with detailed release notes covering versions 12.1.1 through 13.3.1, documenting dependency updates, new debugging features, improved test code readability, CODEOWNERS introduction, and workflow simplification. [2f65725d](https://github.com/electrocucaracha/gh-workflows/commit/2f65725d06d38841345d5d5bbc4a0064f221f14d)

## [13.3.1] - 2026-11-06

### Fixed

- Improved diagnostic summaries reported to issues by stripping ANSI terminal escapes and excluding non-diagnostic JSON metadata, resulting in clearer and more readable output. [eaf817d5](https://github.com/electrocucaracha/gh-workflows/commit/eaf817d527a52410bd6e85ad08a5acbd2039ae3a)

## [13.3.0] - 2026-11-06

### Added

- Enabled a debug input in the version update workflow, allowing maintainers to opt-in to shell tracing in the script for trusted runs, with tracing disabled by default in scheduled runs. [6691c235](https://github.com/electrocucaracha/gh-workflows/commit/6691c2356bb4e6d2884361dd45d16dd23d1b6682)

## [13.2.0] - 2026-11-06

### Added

- Enabled automatic review requests for designated maintainers by introducing a CODEOWNERS file that notifies @electrocucaracha for review on all pull requests modifying code they own. [e9ab3de8](https://github.com/electrocucaracha/gh-workflows/commit/e9ab3de8b687cdf1475bc58cf0cdbf630c5419e3)

## [13.1.3] - 2026-11-06

### Changed

- Updated dependencies to newer versions, specifically setup-rtk and setup-graphify were updated to v13.1.1, and setup-ollama was updated to v2.1.17, with no breaking behavior or security impact introduced. [a41b3613](https://github.com/electrocucaracha/gh-workflows/commit/a41b361343bea6f8ee30109e5fa54d943d1b6be7)

## [13.1.2] - 2026-11-06

### Changed

- Updated dependencies in GitHub workflows to versions v13.1.1 for RTK token saver and Graphify setup actions, and to v2.1.17 for Ollama setup action, without introducing breaking behavior or requiring migrations. [fe98451b](https://github.com/electrocucaracha/gh-workflows/commit/fe98451b144609935c34ed0f980a65cdf971e972)

## [13.1.1] - 2026-11-03

### Changed

- Updated the GitHub workflow and pre-commit hook dependencies to the latest versions, enabling users to benefit from improved features and bugfixes in the RTK token saver and Graphify actions, as well as enhanced compatibility and recent improvements in the ai-prepare-commit-msg pre-commit hook. [5459142b](https://github.com/electrocucaracha/gh-workflows/commit/5459142baf98c47e96f454bb56e3e549c334a606)

## [13.1.0] - 2026-11-03

### Added

- Enabled reusable instruction files for GitHub Copilot in the repository, providing centralized best practices for implementation, formatting, error handling, and testing across Go, Python, shell, and Makefile development, with local overrides permitted as needed. [ea3637c5](https://github.com/electrocucaracha/gh-workflows/commit/ea3637c54d4971c38dc34725ec61b380203a41b9)

## [13.0.1] - 2026-11-01

### Changed

- Optimized test code readability by reformulating test logic in test_improvers.rb and test_linter.rb to reduce dense multi-argument calls and improve ongoing maintainability and traceability of test scenarios without altering any test assertions or underlying logic. [c0b9073f](https://github.com/electrocucaracha/gh-workflows/commit/c0b9073f571c67cd15d7190d03c487bdfcc627de)

## [13.0.0] - 2026-11-01

### Removed

- Simplified the linter workflow to preserve failed logs for later repair, eliminating the need for AI analysis and increasing compatibility for forked or external callers. [ad289a7f](https://github.com/electrocucaracha/gh-workflows/commit/ad289a7f444220ca1119e3928c07f4f99f218a06)

## [12.1.3] - 2026-10-30

### Changed

- Updated several dependencies to their latest versions, including setup-uv, setup-rtk, setup-graphify, run-copilot-agent, setup-ollama, and markdownlint-cli, as well as the ai-prepare-commit-msg hook. [3af3b53d](https://github.com/electrocucaracha/gh-workflows/commit/3af3b53d8269d86cf95ca72f052bf1715d798431)

## [12.1.2] - 2026-10-30

### Changed

- Updated several dependencies to newer versions, including setup-uv, setup-rtk, setup-graphify, run-copilot-agent, and ollama, as well as markdownlint-cli and ai-prepare-commit-msg, which is likely to improve stability and security without requiring any breaking changes or migrations. [9cdaf5d8](https://github.com/electrocucaracha/gh-workflows/commit/9cdaf5d8248870a4cc03fe85b0f9a2eb877b737d)

## [12.1.1] - 2026-10-23

### Changed

- Upgraded several GitHub Actions to newer versions, ensuring compatibility with upstream changes and bringing in bugfixes and performance improvements. [8f0fa8c0](https://github.com/electrocucaracha/gh-workflows/commit/8f0fa8c0acf90de07569a66d774498c3101d235f)

## [12.1.0] - 2026-10-16

### Added

- Enabled detailed release notes for versions 9.5.0 through 12.0.1 in CHANGELOG.md, providing improved historical reference and clarifying configuration and workflow updates across multiple releases. [b07705bc](https://github.com/electrocucaracha/gh-workflows/commit/b07705bcdf0c8f3192dc00a07c3913afa37e67cf)

## [12.0.1] - 2026-10-16

### Changed

- Enabled jscpd ignore markers around shared agent configuration instructions to prevent duplicate code detection tools from flagging these sections, maintaining a clean code health report while preserving necessary guidance for each agent type. [e171e202](https://github.com/electrocucaracha/gh-workflows/commit/e171e202dcee30a16fc1b8fb67f22c2e9ea3a06d)

## [12.0.0] - 2026-10-16

### Removed

- Simplified the publish-release workflow configuration to use a "$" path for variable substitution compatibility and removed the unnecessary YAML document start marker from the .yaml-lint.yml file for cleaner formatting, resulting in no observable impact on users or maintainers. [1b56d09c](https://github.com/electrocucaracha/gh-workflows/commit/1b56d09cb5c798dec4d7ee3ad7b7bdec525707c3)

## [11.0.3] - 2026-10-15

### Changed

- Restructured the release workflow to use a two-step process, introducing a separate job for changelog proposal and publication, and hardened the environment with stricter permission boundaries and immutable tool versions. [e2b5f7be](https://github.com/electrocucaracha/gh-workflows/commit/e2b5f7bedfe0d9dcc145cc557ba40e0bbcf5be60)

## [11.0.2] - 2026-10-15

### Changed

- Optimized GitHub Actions workflows to leverage the latest upstream improvements and bugfixes, thereby enhancing workflow reliability and maintaining security. [f5204d41](https://github.com/electrocucaracha/gh-workflows/commit/f5204d41ab9dbb6afaafd995bb06f59c937818bd)

## [11.0.1] - 2026-10-15

### Changed

- Simplified configuration for code quality checks and formatting to ignore additional directories and combine ignored code checks into a single flag. [35624e91](https://github.com/electrocucaracha/gh-workflows/commit/35624e91e0f4494946237f99efbf6de772f75420)

## [11.0.0] - 2026-10-15

### Removed

- Optimized project configuration by disabling unnecessary rule suppressions, allowing users to re-enable previously disabled rules in the .yaml-lint.yml file. [808bc224](https://github.com/electrocucaracha/gh-workflows/commit/808bc2248e4d6d173eb982c9a4275823fe53fb4d)

## [9.5.2] - 2026-10-15

### Changed

- Optimized the improvers workflow to strictly control copilot runs, require explicit agent allowlisting for graphify tools, and bound all inputs to prevent unintentional repository-wide audits, while also preparing task-specific evidence and enforcing agent allowlist checks. [76f8dc99](https://github.com/electrocucaracha/gh-workflows/commit/76f8dc99b12f27d25cc1b136e9beb0b88fd4c5b7)

## [9.5.1] - 2026-10-15

### Changed

- Updated the pre-commit configuration to utilize the latest version of the ai-prepare-commit-msg hook, v20.3.4, which incorporates upstream fixes and improvements. [50a6dd6e](https://github.com/electrocucaracha/gh-workflows/commit/50a6dd6ecfb6282bf3a8004e076e1bbe8dfcb6f8)

## [10.0.0] - 2026-10-15

### Removed

- Simplified the configuration to allow GitHub Actions' on: trigger key to be parsed as a boolean by enabling the editorconfig-checker Charset rule and introducing a shared yamllint config, making redundant inline suppressions safe to delete. [73785c4b](https://github.com/electrocucaracha/gh-workflows/commit/73785c4bc0b25bebff2e75dd8195b6328052e3af)

## [9.5.3] - 2026-10-15

### Changed

- Simplified lint tooling configuration to prevent pre-commit hook failures by resolving issues with bashate and jscpd checks. [1ac0a9cc](https://github.com/electrocucaracha/gh-workflows/commit/1ac0a9cca5644c7d16831a02fa8a78251094420b)

## [9.5.0] - 2026-10-11

### Added

- Detailed release notes for releases 9.1.1 through 9.4.4 have been documented in CHANGELOG.md, enhancing project documentation and providing clear historical tracking for future reference. [23cf43f7](https://github.com/electrocucaracha/gh-workflows/commit/23cf43f70d2860f0aa106bec7abfafc1df36e8f5)

## [9.4.4] - 2026-10-11

### Changed

- Updated GitHub Actions in workflows to reference specific commit hashes, ensuring reproducible and stable execution by preventing accidental updates due to moving tags or breaking changes in main branches. [a3c04387](https://github.com/electrocucaracha/gh-workflows/commit/a3c043874dc247ce98753c63f0cded0e4a9cb8a2)

## [9.4.3] - 2026-10-09

### Changed

- Upgraded versions files to the latest versions, ensuring compatibility and security for GitHub workflows and pre-commit configuration. [17253968](https://github.com/electrocucaracha/gh-workflows/commit/172539684721af383bad6c551bc3a49b4abc1125)

## [9.4.2] - 2026-10-09

### Changed

- Updated several dependencies to the latest versions: the Copilot usage metrics uploader and downloader actions now use v7.0.2, the Ollama setup action uses v8.0.2, the ai-prepare-commit-msg hook uses v2.1.4, and the other dependency uses v19.10.0. [536cd5cd](https://github.com/electrocucaracha/gh-workflows/commit/536cd5cd22d81fe88a43f0bea311f971b59095c6)

## [9.4.1] - 2026-10-03

### Changed

- Updated the CI/CD and pre-commit system to utilize the latest versions of the linter, Ollama setup, and commit message preparation tools, including the Super-Linter bumped to v9.0.0 for bugfixes and improvements, and the ai-action/setup-ollama upgraded to v2.1.2 for compatibility and bugfixes. [0df06b4e](https://github.com/electrocucaracha/gh-workflows/commit/0df06b4e1880bf64e290783ddbfe850f849a27af)

## [9.4.0] - 2026-10-02

### Added

- Automatically updates the markdownlint-cli npx hook in the pre-commit config to use the latest version from npm, eliminating the need for manual edits and keeping all tools current. [8eb7e1f0](https://github.com/electrocucaracha/gh-workflows/commit/8eb7e1f09b78949e00295f9ee5155b417c913c42)

## [9.3.7] - 2026-10-01

### Changed

- Updated the markdownlint hook to run via npx in the local repository, ensuring compatibility with the latest npm versions that reject git-based installs of Node hooks due to EALLOWGIT errors. [b33708f3](https://github.com/electrocucaracha/gh-workflows/commit/b33708f3128fd4905f55cdde49925aa6543cefe4)

## [9.3.6] - 2026-09-29

### Changed

- Updated the CI environment to utilize the latest versions of setup-uv and setup-ollama, enhancing consistency and security in the CI workflow definitions. [916eea77](https://github.com/electrocucaracha/gh-workflows/commit/916eea77ebd88369f988d06b18581a16c8b8b749)

## [9.3.5] - 2026-09-29

### Changed

- Enabled zizmor to manage policies for action reference pinning, treating actions in this repository with ref-pin and others with hash-pin, while suppressing warnings about unsafe environment usage in setup-graphify and setup-rtk action steps. [81fd55b5](https://github.com/electrocucaracha/gh-workflows/commit/81fd55b5f4df37c917376274e89c90c14bcbf7ae)

## [9.3.4] - 2026-09-29

### Changed

- Simplified the setup of RTK, Graphify, and Copilot CLI agent by extracting installation and setup into reusable composite actions, removing duplicated scripts and centralizing logic without altering workflow behavior. [445671d4](https://github.com/electrocucaracha/gh-workflows/commit/445671d436135046295eda2d70f770c3d0484062)

## [9.3.3] - 2026-09-28

### Changed

- Streamlined Graphify usage steps in GitHub workflows and documentation to directly reference the Graphify graph with MCP tools, clarifying navigation instructions for contributors and strengthening automated verification. [87b0c7d7](https://github.com/electrocucaracha/gh-workflows/commit/87b0c7d792d677e010ede9c8ded5315797ae57d9)

## [9.3.2] - 2026-09-28

### Changed

- Modernized the ai-prepare-commit-msg pre-commit hook to v19.2.4, ensuring improved commit message generation and adherence to current best practices without introducing breaking behavior or migration requirements. [cf5d0889](https://github.com/electrocucaracha/gh-workflows/commit/cf5d088974c874401a81653c1c77fef8987a5dde)

## [9.3.1] - 2026-09-21

### Fixed

- Stabilized documentation consistency and issue titling in the workflow by correcting typos, standardizing issue titles, and reliably including persona roles in Copilot metrics output section headings. [96197407](https://github.com/electrocucaracha/gh-workflows/commit/96197407474def34a6739428e881bf74c9ce23b0)

## [9.3.0] - 2026-09-21

### Added

- Introduced a "Perspective-Based Code Review" job to the improvers workflow, which selects a reviewer persona and uses a Copilot agent to inspect the repository from that persona's focus areas, producing a GitHub issue documenting its findings and increasing review coverage and encouraging diverse perspectives. [601a65ae](https://github.com/electrocucaracha/gh-workflows/commit/601a65aecd11cfa600731c0ecf215aa589bf87d1)

## [9.2.0] - 2026-09-18

### Added

- Enabled Graphify usage and cost metrics reporting in both the improvers and linter GitHub Actions workflows, providing greater transparency into Graphify consumption for each workflow run. [1865c441](https://github.com/electrocucaracha/gh-workflows/commit/1865c441566707818885c9737e3bce994427f8cc)

## [9.1.4] - 2026-09-18

### Changed

- Upgraded versions files to use the latest version of the ai-prepare-commit-msg repository, requiring a migration step to ensure compatibility. [99a53f40](https://github.com/electrocucaracha/gh-workflows/commit/99a53f40a79df1a067e15b626e14e5996d17529f)

## [9.1.3] - 2026-09-18

### Changed

- Updated the pre-commit configuration to use the latest version of dependencies. [8d76a5d7](https://github.com/electrocucaracha/gh-workflows/commit/8d76a5d7ce7898b4e460ff6e18a813ca6b1e130f)

## [9.1.2] - 2026-09-17

### Changed

- Updated the release workflow and pre-commit hook to use the latest versions of ai-action/setup-ollama and ai-prepare-commit-msg for improved reliability and features. [ebd64404](https://github.com/electrocucaracha/gh-workflows/commit/ebd64404c7f990deff4739b206561b17d1d4f57f)

## [9.1.1] - 2026-09-17

### Changed

- Improved the CI workflow for linter tasks by enabling consistent triggers, restricting Copilot CLI runs to merged pull requests, and streamlining graphify usage, thereby reducing the likelihood of issues on closed but unmerged pull requests. [489f9bc9](https://github.com/electrocucaracha/gh-workflows/commit/489f9bc9dc7b0ea61b46680942189af78eeb65bf)

## [9.1.0] - 2026-09-15

### Added

- Detailed release notes for versions 7.1.0 through 9.0.1 have been documented in the project's CHANGELOG.md, improving project documentation and enabling clear historical tracking of features and fixes. [030eb3dc](https://github.com/electrocucaracha/gh-workflows/commit/030eb3dcc20184ffb63d1088122f6f4f4392107e)

## [9.0.1] - 2026-09-15

### Changed

- Enabled graphify-mcp functionality by updating the installation process to use the mcp extra and modifying the mcp server configuration to use graphify-mcp with the correct output file argument. [73d1dc5e](https://github.com/electrocucaracha/gh-workflows/commit/73d1dc5e046f9aa61b8127f3715ff85388dd4844)

## [9.0.0] - 2026-09-15

### Removed

- Simplified the configuration of tools like markdownlint, shellcheck, and yamllint by removing unnecessary rule suppressions in various configuration files, which may require adjustments in the consuming repository's workflows and configuration files. [f26a5589](https://github.com/electrocucaracha/gh-workflows/commit/f26a5589fdf7ace2e87c2e4b64b5971863373085)

## [8.0.2] - 2026-09-15

### Changed

- Optimized the project's maintenance efficiency by removing outdated GitHub Actions and updating the `ci/update_versions.sh` script, resulting in reduced maintenance effort. [bddf7376](https://github.com/electrocucaracha/gh-workflows/commit/bddf737686bd735da48db538d06c7811802445f0)

## [8.0.1] - 2026-09-15

### Changed

- Upgraded several dependencies across GitHub workflows to newer versions, including actions/checkout to v7.0.1, setup-uv to v10.1.0, download-artifact to v8.0.1, and setup-ollama to v2.0.74, while also raising the minimum required Go version to 1.27 in the metrics.yml workflow. [44558726](https://github.com/electrocucaracha/gh-workflows/commit/44558726e440f197daf2e39bb04033f3fe92430f)

## [8.0.0] - 2026-09-15

### Removed

- Enabled more accurate linting and formatting by removing unnecessary rule suppressions and updating configuration files to reflect the project's use of Semantic Line Breaks. [0ddfdc5d](https://github.com/electrocucaracha/gh-workflows/commit/0ddfdc5d7c00e87668eed1815bf5ccb1b476a84f)

## [7.3.1] - 2026-09-15

### Changed

- Eliminated dead configuration by removing stale GitHub Action exceptions from the ci/update_versions.sh script and deleting unused workflow diagram exports. [78f9c579](https://github.com/electrocucaracha/gh-workflows/commit/78f9c5791839173f0715794923a5b5e0192f4065)

## [7.3.0] - 2026-09-10

### Added

- Enabled GitHub workflows to prevent errors caused by exceeding the 65,536-character limit for pull request bodies by setting a static PR body with a brief description and a files summary. [10694cf4](https://github.com/electrocucaracha/gh-workflows/commit/10694cf45de8f9b86ae0fbeea574ce80a9ddf9c8)

## [7.2.3] - 2026-09-11

### Changed

- Modernized version dependencies in GitHub workflows to the latest versions. [0e921b5f](https://github.com/electrocucaracha/gh-workflows/commit/0e921b5f5b3d8caf3bf4a864fc622944a15c0c85)

## [7.2.2] - 2026-09-08

### Changed

- Standardized command invocations in GitHub Actions environments by updating workflows to use the RTK CLI and ensure PATH setup for reliable tooling discovery. [27a48e21](https://github.com/electrocucaracha/gh-workflows/commit/27a48e21fe74f5a95a9a41089480a7dad5f249b6)

## [7.2.1] - 2026-09-08

### Changed

- Improved the clarity and completeness of the repository's GitHub Actions workflows, emphasizing reusable workflows and explaining responsibilities and trigger events to make it easier for users and maintainers to understand and adopt them. [7d5c006c](https://github.com/electrocucaracha/gh-workflows/commit/7d5c006c2b04fb7392c3d6e39747485d1f7e8a64)

## [7.2.0] - 2026-09-05

### Added

- Enabled display of funding links on the repository page to help sustain ongoing open source development through GitHub Sponsors and Buy Me a Coffee sponsorships. [68755bd1](https://github.com/electrocucaracha/gh-workflows/commit/68755bd1f1ece8361587d9348f51022323311732)

## [7.1.0] - 2026-09-04

### Added

- Enabled repository badges and authentication for Copilot in CI environments, and introduced code quality automation, modernized linter workflow documentation, and updated GitHub Super-Linter badge link. [bed6c5dd](https://github.com/electrocucaracha/gh-workflows/commit/bed6c5dde1aad2a9ce9a1ca2bea5c5e5eb98308a)

## [7.0.8] - 2026-09-04

### Changed

- Enabled code quality automation via the introduction of jscpd duplicate code and prettier formatting checks via pre-commit, enforcing standards and improving maintainability across the codebase. [7362342e](https://github.com/electrocucaracha/gh-workflows/commit/7362342ec4b465d80999556fae6bb61b3e56f010)

## [7.0.7] - 2026-09-04

### Changed

- Updated the GitHub Super-Linter badge link to accurately reflect the current CI workflow name, changing from "Lint codebase" to "CI: Lint and Static Checks", with no impact on breaking behavior or migration requirements. [0504c62a](https://github.com/electrocucaracha/gh-workflows/commit/0504c62ac522b7e1da128f8bc7b3bf683b6df1be)

## [7.0.6] - 2026-09-04

### Changed

- Simplified linter failure diagnosis by delegating to the principal software engineer agent, eliminating intermediate parsing and reporting steps and establishing traceable expert-level analysis on failure. [8167d57d](https://github.com/electrocucaracha/gh-workflows/commit/8167d57d4d0e03dafe2e78593ecfc238cf54df75)

## [7.0.5] - 2026-09-04

### Changed

- Standardized and clarified workflow step names in GitHub Actions files for improved maintainability and explicitness of CI step purposes. [eae4abff](https://github.com/electrocucaracha/gh-workflows/commit/eae4abffd771a6f0844908dac04792c4fa83d2a8)

## [7.0.4] - 2026-09-04

### Changed

- Enabled repository lines-of-code metrics reporting through the introduction of a new metrics.yml workflow, which triggers on pushes and pull requests with no breaking behavior or migration requirements. [0ca0a2cd](https://github.com/electrocucaracha/gh-workflows/commit/0ca0a2cddeee246ba1e9e7dbc26ba603500cd333)

## [7.0.3] - 2026-09-04

### Changed

- Enhanced linter workflow maintainability, observability, and diagnostic quality through improved Copilot integration and analysis, as well as the collection of usage metrics in the workflow summary. [5d5ece4f](https://github.com/electrocucaracha/gh-workflows/commit/5d5ece4fd948c397a99a3ff2baca8488aab9565b)

## [7.0.2] - 2026-09-04

### Changed

- Modernized the linter workflow documentation to integrate with the Copilot CLI, replacing the `models: read` permission with the required `COPILOT_TOKEN` secret and clarifying secret and permission boundaries for the new analysis and reporting workflow steps. [c947fd74](https://github.com/electrocucaracha/gh-workflows/commit/c947fd746cf23479cd604495cca9d8dada251509)

## [7.0.1] - 2026-09-04

### Changed

- Stabilized the readability of the readme overview section by reformatting long paragraphs into semantically broken lines, making the text easier to review and edit without altering the content. [5615674e](https://github.com/electrocucaracha/gh-workflows/commit/5615674ea0c58265d6a7f9c0477924d17fe13ba5)

## [7.0.0] - 2026-09-04

### Removed

- Eliminated the hardcoded model value for the Copilot GitHub Action, allowing it to use its own default model version and improving maintainability and flexibility. [e73e7bcd](https://github.com/electrocucaracha/gh-workflows/commit/e73e7bcd1ccb7e89e599ddc3b9b708b31a891d6d)

## [6.7.1] - 2026-09-04

### Changed

- Modernized the GitHub Copilot model used in the linter workflow to gpt-4.1, resulting in improved code analysis quality with no breaking behavior or migration requirements. [5b56e3f3](https://github.com/electrocucaracha/gh-workflows/commit/5b56e3f31347a270fb8b17c2d550003caee39bfc)

## [6.7.0] - 2026-09-04

### Added

- Enabled authentication for Copilot in CI environments by requiring the COPILOT_TOKEN secret in both improvers and linter GitHub workflows. [51b5597c](https://github.com/electrocucaracha/gh-workflows/commit/51b5597c334c7ed813add274c426291771be1b4c)

## [6.6.1] - 2026-09-04

### Changed

- Modernized repository badges in the readme to use the correct URLs after the project's name change from gh-workflows-msg to gh-workflows. [bd1b9a96](https://github.com/electrocucaracha/gh-workflows/commit/bd1b9a968a0dd1880feca57c5e89f3f3035cbb22)

## [6.6.0] - 2026-09-04

### Added

- Modernized changelog entries for prior releases, enabled quick project metrics in the documentation, and resolved linter workflow issues to improve transparency and maintain a complete release history. [5ceecaa9](https://github.com/electrocucaracha/gh-workflows/commit/5ceecaa957515a8bf3d8624b14c0b95f4783f429)

## [6.5.0] - 2026-09-04

### Added

- Enabled quick project metrics in the documentation by introducing new readme badges for code style, CI status, visitor count, and code statistics, and by counting lines of code using the scc tool on each push and pull request. [175cf595](https://github.com/electrocucaracha/gh-workflows/commit/175cf595ec4d76504d63aec0f6e3f2a4b15ffe92)

## [6.4.1] - 2026-09-04

### Fixed

- Corrected the GitHub Actions linter workflow to properly recognize and reference outputs or contexts. [aa8207e0](https://github.com/electrocucaracha/gh-workflows/commit/aa8207e0068549c3ee1715a3893d4be00f42290a)

## [6.4.0] - 2026-09-04

### Added

- Modernized documentation for releases 6.3.0 to 6.3.3 with detailed changelog entries, providing improved release transparency and a complete project history for recent changes. [a6600c6f](https://github.com/electrocucaracha/gh-workflows/commit/a6600c6faaf61b0e2577d9d83519045ecfad40de)

## [6.3.3] - 2026-09-04

### Changed

- The readme documentation now uses bold text to highlight the benefits of centralizing GitHub workflows, improving readability and emphasizing key advantages. [727595f9](https://github.com/electrocucaracha/gh-workflows/commit/727595f933bacf99a130782687f610ebd0e2c6a6)

## [6.3.2] - 2026-09-04

### Changed

- Enabled the GitHub linter workflow to run reliably with AI linter analysis by installing required tools only when necessary. [5c23024d](https://github.com/electrocucaracha/gh-workflows/commit/5c23024d318c6235637c63f83f7881fb1ac86955)

## [6.3.1] - 2026-09-04

### Changed

- The readme was modernized to promote best practices, simplify maintenance, and improve governance by emphasizing the purpose and benefits of using centralized, reusable GitHub Actions workflows. [39f90eba](https://github.com/electrocucaracha/gh-workflows/commit/39f90eba473f853248afa456a030271da5f786bb)

## [6.3.0] - 2026-09-04

### Added

- Enabled release transparency by providing a comprehensive project history through detailed changelog entries for versions 6.1.0–6.2.2, summarizing new features, fixes, and documentation improvements. [5c3faf51](https://github.com/electrocucaracha/gh-workflows/commit/5c3faf51419b0180a329842e4d1734d990614ff2)

## [6.2.2] - 2026-09-04

### Changed

- Clarified the workflow responsibilities and relationships between validation, maintenance, and release paths for repository automation by introducing new diagrams and explanations for the linter, release, and workflow lifecycle. [31363870](https://github.com/electrocucaracha/gh-workflows/commit/31363870c34331970e63760fc4ffb0561d7fc2d0)

## [6.2.1] - 2026-09-04

### Changed

- Updated the pre-commit configuration to leverage the latest bugfixes and improvements from shellcheck-py v0.11.0.1-1 and ai-prepare-commit-msg v15.2.2. [bbbfda0e](https://github.com/electrocucaracha/gh-workflows/commit/bbbfda0efdd8f23d5ae77755fcb05afa93136d2a)

## [6.2.0] - 2026-09-04

### Added

- Enabled maintainers to more easily keep version files up to date by providing a detailed explanation of the update workflow, a how-to guide for consuming the reusable workflow, and a reference page documenting the workflow contract and implementation details. [6aa34478](https://github.com/electrocucaracha/gh-workflows/commit/6aa3447896c4ecea8ed2819b6e3e2bb2d6e06924)

## [6.1.1] - 2026-09-04

### Fixed

- Stabilized the linter summary output in GitHub Actions by correcting the jq filter to use standard double quotes, ensuring proper interpretation and preventing YAML parsing errors. [73dccddb](https://github.com/electrocucaracha/gh-workflows/commit/73dccddb1919cf93f25b157b5d11df0146369f9a)

## [6.1.0] - 2026-09-04

### Added

- Enabled detailed changelog entries for versions 5.5.0 and 5.6.0, documenting new features and security improvements, and clarified secrets inheritance in the 6.0.0 release by removing a confusing example from the workflow documentation, improving release transparency and user understanding of project evolution. [41dfd127](https://github.com/electrocucaracha/gh-workflows/commit/41dfd1271e6e8891e9c9621574d499ab97796fda)

## [6.0.0] - 2026-09-04

### Removed

- Simplified the shared workflow documentation by clarifying the recommended secrets inheritance usage through the removal of an unnecessary example that could cause confusion about explicit inheritance requirements. [13425cea](https://github.com/electrocucaracha/gh-workflows/commit/13425cea26a65ca6969b8c989a3b0073f2122fe8)

## [5.6.0] - 2026-09-04

### Added

- Enabled explicit authentication for reusable workflows by requiring the WORKFLOW_TOKEN secret in the workflow_call configuration, thereby improving security and preventing accidental execution without proper credentials. [5bee7510](https://github.com/electrocucaracha/gh-workflows/commit/5bee7510aa5842c2d36f269bfdc7f010ad0a38c1)

## [5.5.0] - 2026-09-04

### Added

- Enabled detailed changelog entries for versions 5.1.0 to 5.4.3, including summaries of new features, improvements, and fixes, thereby improving release transparency and helping users track project evolution. [028e21e2](https://github.com/electrocucaracha/gh-workflows/commit/028e21e27a63263162f59a7c607d51e2d026412d)

## [5.4.3] - 2026-09-04

### Changed

- Optimized workflow permissions to reduce privilege surface and align with GitHub's best practices, while also enhancing workflow isolation by introducing branch-specific concurrency. [a9808dbf](https://github.com/electrocucaracha/gh-workflows/commit/a9808dbf8b9751a27d3f9304fef3d0a38f37e4a0)

## [5.4.2] - 2026-09-02

### Changed

- Improved the layout and positioning of workflow components in the Improvers Workflow diagram. [125a1e6a](https://github.com/electrocucaracha/gh-workflows/commit/125a1e6a6a1807dad8e255bf8b85e3c998bf35ee)

## [5.4.1] - 2026-09-02

### Changed

- Streamlined linting error aggregation to produce a compact, actionable summary suitable for automated analysis, while maintaining fallback logic to surface raw output for debugging in the absence of structured errors. [74d76b7e](https://github.com/electrocucaracha/gh-workflows/commit/74d76b7e7c6c14485e0ed8399f56810a8a037cfb)

## [5.4.0] - 2026-09-02

### Added

- Enabled consistent linter adoption and easier onboarding for new consumers with the addition of a reusable linter workflow, including a how-to guide and reference page detailing workflow inputs, environment variables, and failure handling. [2f95b2d5](https://github.com/electrocucaracha/gh-workflows/commit/2f95b2d5b581b168afa3d5775a141b864d7f9c0f)

## [5.3.0] - 2026-09-02

### Added

- Improved linting error reporting now provides detailed output for each failure, including overall Super-Linter summary and log excerpts, significantly enhancing visibility into linter failures and streamlining troubleshooting. [4b935fa4](https://github.com/electrocucaracha/gh-workflows/commit/4b935fa43dd23746d2e2c39e27a4e5224c448978)

## [5.2.4] - 2026-09-02

### Changed

- Upgraded the Biome schema to version 2.5.11 to ensure compatibility with new configuration options and tooling improvements, and excluded SVG files from processing to prevent unnecessary formatting and potential errors on assets. [2932de3c](https://github.com/electrocucaracha/gh-workflows/commit/2932de3c45b578cfe14915d7abc3b6b633cf8a00)

## [5.2.3] - 2026-09-02

### Changed

- Clarified the layout and arrow flows in the Improvers workflow diagrams to improve their clarity and maintainability without altering any functional content. [4433811a](https://github.com/electrocucaracha/gh-workflows/commit/4433811af8821728618451f4c6d18f6bd05a57a9)

## [5.2.2] - 2026-09-01

### Changed

- The documentation for the Improvers workflow now includes a visual diagram that provides a clear and concise overview of the workflow steps. [9f560d1d](https://github.com/electrocucaracha/gh-workflows/commit/9f560d1d69856ec560190de4977a638062234b67)

## [5.2.1] - 2026-09-01

### Changed

- Standardized table column widths and alignment in how-to and reference docs to improve readability and maintain consistency across documentation, and updated the workflow title in the quickstart tutorial to use "codebase" for stylistic consistency. [906f844b](https://github.com/electrocucaracha/gh-workflows/commit/906f844b75ce9dae1afcad68a74c29e4a5c0b645)

## [5.2.0] - 2026-09-01

### Added

- Enabled repository maintainers to onboard, configure, and troubleshoot the improvers workflow with minimal friction by providing comprehensive setup and usage instructions. [5f71be4d](https://github.com/electrocucaracha/gh-workflows/commit/5f71be4db8cea4598384084abe166142ae7228f1)

## [5.1.0] - 2026-08-31

### Added

- Introduced a comprehensive CHANGELOG.md following Keep a Changelog and Semantic Versioning conventions, detailing all significant additions, removals, and fixes across project versions and improving transparency and maintenance by centralizing release notes and rationale for changes. [07251a50](https://github.com/electrocucaracha/gh-workflows/commit/07251a502e58a09224734d81db5da0eeb34a7509)

## [5.0.0] - 2026-08-31

### Removed

- Hardened the linter workflow in GitHub Actions by removing an unnecessary permissions field, reducing potential security exposure and aligning with best practices without impacting linter execution. [6c4b2998](https://github.com/electrocucaracha/gh-workflows/commit/6c4b29985a7b0b99057f4f03c91b174a712617a6)

## [4.0.1] - 2026-08-31

### Changed

- Simplified the repository map generation workflow by integrating it into the run-improvers job, removing the need for the prepare job and its associated artifact upload/download steps. [ae28d6fc](https://github.com/electrocucaracha/gh-workflows/commit/ae28d6fc6942cb2f30526a83947b0d27c2aee5e4)

## [4.0.0] - 2026-08-31

### Removed

- Simplified the workflow's permissions block by eliminating the unnecessary copilot-requests permission. [8698e6b1](https://github.com/electrocucaracha/gh-workflows/commit/8698e6b1ee38de13917f46373276c0a56440dfa9)

## [3.2.0] - 2026-08-31

### Added

- Enforce stricter error handling in CI workflows by halting on agent failure, ensuring unnoticed issues are surfaced earlier and improving reliability and visibility of agent-related errors. [0300f655](https://github.com/electrocucaracha/gh-workflows/commit/0300f655ee3faf520e4fae507ec99e914677668b)

## [3.1.0] - 2026-08-31

### Added

- Enabled automated codebase cleanup and rigorous testing through the introduction of the Universal Janitor agent and QA subagent, which formalize best practices for code quality and maintenance. [32b49d45](https://github.com/electrocucaracha/gh-workflows/commit/32b49d452dedcee512a2e3ea1d15c8910e415548)

## [3.0.2] - 2026-08-31

### Fixed

- Hardened the workflow's permissions by restricting access to copilot-requests, aligning with GitHub security best practices and reducing the risk surface without impacting functionality. [28cede27](https://github.com/electrocucaracha/gh-workflows/commit/28cede2774812540562c1688802f3a6e5ad1d70d)

## [3.0.1] - 2026-08-31

### Fixed

- Resolved runtime errors during CI runs by ensuring the workflow can locate and invoke the correct server through the addition of the required mcpServers key to the improvers workflow configuration. [95fefaf7](https://github.com/electrocucaracha/gh-workflows/commit/95fefaf74df75480064bcec54e75ec0c9ecd5048)

## [3.0.0] - 2026-08-31

### Removed

- Simplified the setup for certain GitHub Copilot integrations by removing the mcpServers configuration and granting write access to copilot-requests. [c885f3d5](https://github.com/electrocucaracha/gh-workflows/commit/c885f3d50ac49254e11527a0d7dcbc11113b8094)

## [2.0.0] - 2026-08-31

### Removed

- Streamlined the Copilot CLI job workflow by eliminating the download of a repository map, installation of rtk token saver, and setup of the Graphify MCP server, reducing potential points of failure without impacting job functionality. [4b8bc229](https://github.com/electrocucaracha/gh-workflows/commit/4b8bc229e948060d5cf6c67f059daa9a700ab617)

## [1.2.1] - 2026-08-31

### Changed

- Streamlined the workflow setup by replacing manual pip installation of Graphify with the uvx tool, simplifying dependency management and reducing setup steps, with no impact on repository artifacts or downstream jobs. [5536c6f4](https://github.com/electrocucaracha/gh-workflows/commit/5536c6f47b5d12846f4d6f851ee214a532b196a2)

## [1.2.0] - 2026-08-29

### Added

- enabled standardized code formatting across the project by introducing biome.json with indentation style set to spaces and width to 2, preparing for future integration with Biome tools. [cc2b9641](https://github.com/electrocucaracha/gh-workflows/commit/cc2b964150614ac02b0148bb304219aac322bb59)

## [1.1.0] - 2026-08-29

### Added

- Standardized formatting for shell scripts by enabling 4-space indentation and configuring automated style validation with disabled charset checks. [b248f48a](https://github.com/electrocucaracha/gh-workflows/commit/b248f48abf5d2799c73e0f65b7c8c4770b4a2e04)

## [1.0.1] - 2026-08-29

### Changed

- Enabled the maintenance, update, and release workflows to be invoked as reusable workflows via `workflow_call`, improving modularity and enabling other workflows or repositories to programmatically reuse these automation paths. [b46f1f7e](https://github.com/electrocucaracha/gh-workflows/commit/b46f1f7e12ea1eb7992b3281c2f1f7f74ef92776)

## [1.0.0] - 2026-08-28

### Added

- Enabled automated workflows for code validation, maintenance, release management, and dependency updates, triggered by various events and schedule-based triggers. [ee89c46d](https://github.com/electrocucaracha/gh-workflows/commit/ee89c46dafdc61c3bd5429b46b1a5257d06ecb10)
