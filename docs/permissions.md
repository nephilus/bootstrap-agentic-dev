# Permissions and policies starter

`templates/opencode/opencode.json` is the sanitized permissions and policies starter for the unsandboxed TUI orchestrator. It keeps the shape of the live ruleset with placeholder providers, plugins, and MCP servers. `templates/opencode/cli.json` is the matching plugin list shape.

## How rules are evaluated

Both `permissions` and `policies` are ordered rule lists. Each rule has `action`, `resource`, and `effect` (`allow`, `ask`, or `deny`). **Last matching rule wins.** That ordering is deliberate:

1. Put a broad `*` rule first to set the default for the action.
2. Add specific allows after it.
3. Put sensitive asks after the allows so they override any broad allow for those exact paths.

For example, `external_directory` starts with `*` -> `ask`, then allows ordinary work and cache paths, then re-asks for agent state, `gh` config, and SSH paths. If you move a sensitive ask above the allows, it can be shadowed by a later matching allow. `scripts/audit.sh` checks that the broad `*` ask precedes the specific allows.

`policies` use the same shape with action names such as `provider.use`, `mcp.use`, `plugin.use`, `websearch.use`, and `tool.use`. Broad `*` denies precede specific allows, so anything not explicitly allowlisted stays denied.

## Ruleset shape

### Permissions

- `shell` `*` -> `allow`
- `edit` `*` -> `allow`
- `external_directory` `*` -> `ask`
- `external_directory` allows: `$HOME/Work/*`, `/tmp/*`, `/var/tmp/*`, `$HOME/.local/*`, `$HOME/.config/opencode/*`, `$HOME/.agents/*`, `$HOME/.cache/*`
- `external_directory` sensitive asks: `$HOME/.local/state/agent-hook/*`, `$HOME/.config/agent-hook/*`, `$HOME/.config/gh/*`, `$HOME/.ssh/*`
- `read` asks: `*.env`, `*.env.*`, `$HOME/.ssh/*`
- `webfetch` `*` -> `allow`
- `<mcp>_*` -> `allow` (starter uses `search-mcp_*`)
- `subagent` `*` -> `ask`

### Policies

- `provider.use`: `*` deny, then allow the providers declared in `providers` (`llm`, `local`, `openai`, `hosted` in the starter).
- `mcp.use`: `*` deny, then allow the declared MCP server (`search-mcp`).
- `plugin.use`: `*` deny, then allow the declared plugins and the approved local plugin files under `$HOME/.config/opencode/plugins/`.
- `websearch.use`: `*` deny, then allow the configured provider (`search`).
- `tool.use` hard denies for shell commands: `shell:git push *`, `shell:git commit *`, `shell:rm *`, `shell:sudo *`.

### Reviewer subagent

The `reviewer` agent is read-only: it denies shell, edit, and nested subagents. Use read-only agents for review and independent verification where the harness supports them; the separate fresh verifier still runs the repo verification skill.

## Why autonomy was relaxed based on logs

The first ruleset was much stricter and asked for almost every capability. Reviewing the ask-queue history and credential-proxy decision logs showed the same pattern repeatedly:

- Most asks were routine capability grants: work-tree reads, caches, package tooling, and allowlisted MCP calls that the Chief granted anyway. The round trip cost time and stalled workers on questions with one obvious answer.
- The actual risk was concentrated in a small set of actions: irreversible shell commands (`git push`, `git commit`, `rm`, `sudo`) and sensitive reads (`*.env`, SSH paths, `gh` config, agent runtime state). Those are the actions that deserve a hard deny or an explicit ask.
- Secret exfiltration was already constrained by the sandbox and credential proxy: workers never hold provider keys or connector tokens, and hard-denied paths are refused before any asker runs.

The starter therefore grants `shell`, `edit`, and `webfetch` broadly, keeps sensitive reads and external state as asks, and moves irreversible commands to `tool.use` hard denies. Workflow rules (branch + PR + fresh verifier) provide the layer of review that a blanket shell ask used to provide, without stopping every routine command.

Logs are a design input, not a permanent license. If an audit shows a new class of risky invocation or a sensitive path exposed by a broad allow, tighten the ruleset and check the change in the audit.

## Current runtime and state

The live Chief runtime is Pi 1.10.0 (`$HOME/.moshi/chief`, profile model `deepseek-flash`, thinking high), with omp dormant at `$HOME/.omp/profiles/chief`. This opencode starter stays the ruleset shape for the unsandboxed TUI orchestrator. State and watcher paths follow the current setup: the standing board is `$HOME/.local/state/omp-project-status/board.json` with rolling history in `board-history.db`, the slim workflow ledger is `$HOME/.local/state/chief-ops/state.json`, and the two Moshi watchers (`credgate ask-queue` every 30s, which runs `ask-answer.sh auto`, and `nono policy requests` every 1m) are armed only while workers are active via `chief-ops watch start|stop` with a default `--for 2h` expiry fallback. There is no `state.board`, no `events.jsonl`, and no manual 24h watcher window.

## How to audit the ruleset

Run the repo audit:

```sh
bash scripts/audit.sh
```

It checks:

- `templates/opencode/opencode.json` parses as JSON and `templates/opencode/cli.json` has a plugins list.
- The provider allowlist is present and each declared provider is allowed after the broad deny.
- `subagent` resolves to `ask` (last matching permission rule).
- All four `tool.use` denies for `git push`, `git commit`, `rm`, and `sudo` are present and not overridden later.
- The broad `external_directory` `ask` precedes the specific allows, and sensitive asks resolve after the allows.
- Policies use a broad `*` deny before specific allows for provider, MCP, plugin, and websearch actions.
- `provenance.json` references resolve to the listed layer repos.
- No secret-like content, personal home paths, or literal private IPs are present in the repo.

For a live config, compare it against the template and the layer docs during the periodic audit in [auditing.md](auditing.md). Check the effective rules, not only the presence of a line: reordering, a new broad allow after a sensitive ask, or a new provider without a matching policy allow all change behavior even when the file still parses.
