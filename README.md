# bootstrap-agentic-dev

Blueprint for an agentic development setup built from small, auditable layers: an unsandboxed Chief TUI orchestrator on the host, a fleet of fresh workers sandboxed by nono profiles, a credential proxy and ask queue that keep secrets out of the sandbox, a pane multiplexer and task daemon that wake the Chief instead of polling, and an evidence-gated workflow (brief, launch, verify, PR, record-land). This repo documents the reference architecture, ships sanitized starter templates and an audit script, and points at the layer repos that own each piece.

Status: blueprint. The layer repos own implementation; this repo owns the explanation and starter shape.

## Layer diagram

```text
+------------------------------------------------------------------+
| Chief (unsandboxed TUI orchestrator on the host)                 |
| plans work, writes briefs, launches workers, triages asks,       |
| reviews evidence, opens and merges PRs after a fresh verifier    |
+----------------+----------------------------------+--------------+
                 | moshi-hook chief launch          | ask-queue triage
                 v                                  v
+-------------------------------+     +----------------------------+
| Worker fleet (fresh pi/omp    |     | credgate credential proxy  |
| agents in nono profiles)      |---->| + ask queue                |
| repo worktrees, root-free     |     | injects approved creds,    |
| checks, commits, evidence     |     | hard-denies secrets/state, |
+----------------+--------------+     | queues asks for 10 minutes |
                 | commits / PR       +----------------------------+
                 v
+------------------------------------------------------------------+
| Layer repos: agent-sandbox, chief-ops, pstack-setup,             |
| omp-project-status, opencode-project-status, hc-tidy             |
+------------------------------------------------------------------+
```

## Quick links

- [docs/architecture.md](docs/architecture.md) — layers, data flow, and why each piece exists.
- [Chief support tooling](docs/architecture.md#chief-support-tooling): the self-built layer repos, each with a GitHub link and one line on what it provides to the Chief.
- [docs/authority-model.md](docs/authority-model.md) — Chief, sandboxed worker, and VM/rollout verifier lanes; root `sudo-request` flow.
- [docs/permissions.md](docs/permissions.md) — OpenCode permissions and policies starter, hard-deny rules, and how to audit them.
- [docs/workflow.md](docs/workflow.md) — repo-readiness gate, fresh-worker brief, launch, verifier, PR gates, merge, record-land, teardown, board update.
- [docs/auditing.md](docs/auditing.md) — periodic drift, policy, provenance, and secret audits and how to run `scripts/audit.sh`.
- [templates/opencode/](templates/opencode/) — sanitized `opencode.json` permissions/policies starter and `cli.json` plugin shape.
- [templates/agents/](templates/agents/) — sanitized `AGENTS.md` agent contract and `workers.toml` registry.
- [templates/systemd/](templates/systemd/) — user-level unit examples for a hook daemon, a loopback web client, and a tidy timer.
- [templates/nono/](templates/nono/) — pointer to the `agent-sandbox` repo for profile schema, credgate, and ask queue.
- [scripts/audit.sh](scripts/audit.sh) — self-contained policy, provenance, and secret audit.
- [provenance.json](provenance.json) — layer repos and the commits this blueprint was read from.
- [.agents/skills/verify-bootstrap-agentic-dev/SKILL.md](.agents/skills/verify-bootstrap-agentic-dev/SKILL.md) — repo verification skill and feature map.

## Run the audit

```sh
bash scripts/audit.sh
```

It exits 0 when `templates/opencode/opencode.json` is valid and keeps the policy invariants, `provenance.json` references resolve to the listed layer repos, and the repo is secret-free with sanitized paths. Any failure prints `FAIL:` and exits non-zero.

## What to adapt

- Host-specific paths: replace `$HOME` and `<project>` placeholders with your home and repo layout; keep paths out of committed docs and units where possible.
- Worker commands: point `templates/agents/workers.toml` at the agent commands installed on your host and choose the default, role, and project mappings.
- Sandbox profile and proxy: install `agent-sandbox` and adapt `host/agent-profile.json`, `host/credgate.policy.json`, and the systemd units to your filesystem, network, and credential routes.
- Permissions starter: start from `templates/opencode/opencode.json`, keep the hard denies and ask rules, and add only the provider, MCP, plugin, and websearch allowlist entries you actually use.
- Evidence scaffolding: copy `.pstack/evidence.yml`, `enforce/evidence-check.mjs`, `.github/workflows/evidence.yml`, and `.github/pull_request_template.md` into every project repo before work starts.
- Verification skill: replace `.agents/skills/verify-bootstrap-agentic-dev/` with a `verify-<app>` skill for your app that launches the real surface, drives mapped features, captures artifacts, and cleans up.
- Provenance: update `provenance.json` with the SHAs you actually read and the layers your docs reference; `scripts/audit.sh` checks the references resolve.
- Notification and pane tooling: wire your multiplexer daemon and board/ledger integration; the workflow assumes launch, completion notification, pane teardown, and a file-backed board.
