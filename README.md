# bootstrap-agentic-dev

Blueprint for an agentic development setup organized around one loop: an owner brief or issue becomes a verified, merged change, recorded in the ledger and reflected on the standing board, before the next unit starts. The unsandboxed Chief coordinates on the host. Each work unit gets a fresh sandboxed worker, then a separate fresh verifier, and every commit and PR carries mechanical evidence. This repo documents the loop, the core technologies behind it, the tooling that owns each step, sanitized starter templates, an audit script, and links to the layer repos that own the implementation.

Status: blueprint. The layer repos own implementation; this repo owns the explanation and starter shape.

## Loop at a glance

```text
Owner brief / issue
     |  standing rules: AGENTS.md thin TOC + $HOME/.agents/docs/*, MEMORY.md
     v
[1] Triage + readiness gate --- chief-dispatch skill, check-repo-ready.sh, verify-<app>
     v
[2] Fresh brief + launch --- workers.toml registry, moshi-hook chief launch, pi/omp/agy
     v
[3] Implement in nono --- nono profile, credgate proxy + ask queue, sudo-request, watch start
     v
[4] Evidence + verifier --- fresh verifier agent, verify-<app> harness, capture-proof, evidence gate
     v
[5] PR + CI gates --- evidence-check.mjs (commit + PR), GitHub Actions, pull_request_template
     v
[6] Merge + record-land --- chief-ops record-land, state.json ledger, board + history
     v
[7] Teardown + board --- hc kill/rm, hc-tidy backstop, watch stop, project-update, handoff
     v
Next unit / daily 09:00 review --- DAILY-REVIEW.md, board cleanup, MEMORY.md rationalization
```

The full loop with commands, owners, and state per step is in [docs/loop.md](docs/loop.md). The architecture and layer ownership are in [docs/architecture.md](docs/architecture.md).

## Quick links

- [docs/loop.md](docs/loop.md) - the agentic development loop end to end, the tooling that supports each step, core technologies, and the tooling map.
- [Core technologies](#core-technologies) - the eight technologies underneath the loop in one table; full detail stays in [docs/loop.md](docs/loop.md#core-technologies).
- [Self-built tooling](#self-built-tooling) - the seven self-built layer repos, their roles, and the loop steps they support; the detailed ownership table is in [Chief support tooling](docs/architecture.md#chief-support-tooling).
- [docs/architecture.md](docs/architecture.md) - layers, data flow, and why each piece exists.
- [docs/authority-model.md](docs/authority-model.md) - Chief, sandboxed worker, and VM/rollout verifier lanes; root `sudo-request` flow.
- [docs/permissions.md](docs/permissions.md) - OpenCode permissions and policies starter, hard-deny rules, and how to audit them.
- [docs/workflow.md](docs/workflow.md) - repo-readiness gate, fresh-worker brief, launch, verifier, PR gates, merge, record-land, teardown, board update.
- [docs/auditing.md](docs/auditing.md) - periodic drift, policy, provenance, and secret audits and how to run `scripts/audit.sh`.
- [templates/opencode/](templates/opencode/) - sanitized `opencode.json` permissions/policies starter and `cli.json` plugin shape.
- [templates/agents/](templates/agents/) - sanitized `AGENTS.md` agent contract and `workers.toml` registry.
- [templates/systemd/](templates/systemd/) - user-level unit examples for a hook daemon, a loopback web client, and a tidy timer.
- [templates/nono/](templates/nono/) - pointer to the `agent-sandbox` repo for profile schema, credgate, and ask queue.
- [scripts/audit.sh](scripts/audit.sh) - self-contained policy, provenance, and secret audit.
- [provenance.json](provenance.json) - layer repos and the commits this blueprint was read from.
- [.agents/skills/verify-bootstrap-agentic-dev/SKILL.md](.agents/skills/verify-bootstrap-agentic-dev/SKILL.md) - repo verification skill and feature map.

## Core technologies

| Technology | What it is | What it does in the loop | Tooling / owner link |
| --- | --- | --- | --- |
| nono sandbox profiles | OS-level deny-by-default sandbox profile for workers, with seccomp-notify interception for out-of-grant requests. | Keeps host state, writes, sudo, and secrets inaccessible; narrow grants cover the worktree, temporary directories, package caches, read-only repo and skill paths, selected runtime sockets, proxy-mediated network, and required worker environment variables. A whole-home grant is avoided because sandbox rules cannot carve denies out of a granted parent. | [`agent-sandbox`](https://github.com/nephilus/agent-sandbox) |
| credgate credential proxy and ask queue | Local Unix-socket approval bridge with a file-backed ask queue. | Checks hard-denied paths and policy rules before any asker runs, injects credentials for approved upstream routes so workers never hold provider keys or connector tokens, writes mode-0600 request files in a mode-0700 queue with a ten-minute deadline, denies missing, malformed, or expired answers, appends each decision to a hash-chained audit log, and can surface a denial hint. The 30s `credgate ask-queue` watcher runs `ask-answer.sh auto`, which deterministically grants allowlisted read-only non-secret reads, denies secret/deny paths, non-read ops, writes outside `$WORKDIR`/`/tmp`, and unknown capabilities, and cards ambiguous reads or broad parents; the Chief still uses `ask-answer.sh pending`, `show`, `grant`, and `deny` manually. `sudo-request` records exact privileged argv for owner review without executing it. | [`agent-sandbox`](https://github.com/nephilus/agent-sandbox) |
| Pi/omp harness and agy (Antigravity CLI) | Agent harnesses that run a fresh agent per work unit; supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems); Pi 1.10.0 is the Chief runtime and `omp` is the dormant fallback. | Runs the Chief in `$HOME/.moshi/chief` with profile model `deepseek-flash` and thinking high, and resolves workers from `$HOME/.agents/workers.toml`. Each worker launches inside the shared nono profile through its shim; agy uses the same nono profile and shim pattern and is selected explicitly; the shared profile grants `$HOME/.config/antigravity` and a read-only `$HOME/.gemini` for agy's startup extension scan, agy stores its OAuth token in the file store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` because the sandbox has no keyring, and its shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set. Brief-first launches keep author and verifier separate. Handoff and memory are not auto-loaded, so after appointment, restart, compaction, or `/clear` run `moshi-hook chief memory` and `moshi-hook chief tasks` and read the standing board. | Worker registry and shims in [`agent-sandbox`](https://github.com/nephilus/agent-sandbox) |
| Moshi, moshi-hook, and hc multiplexer daemons | Systemd user daemons that keep the Chief asynchronous. | `moshi-hook chief launch <agent> <dir> "<brief>"` starts a worker in a named pane and opens a task record; completion notifications wake the Chief; timers and reminders use the same daemon. `chief-ops watch start` and `watch stop` arm and cancel the two worker-only watchers (`credgate ask-queue` every 30s, which runs `ask-answer.sh auto`, and `nono policy requests` every 1m; label-idempotent, default `--for 2h` expiry fallback). `hc` inventories panes and teardown is explicit with `hc kill <pane>` then `hc rm <pane>`. The daemons hold live agent facts only, not repo facts or workflow state. | Systemd unit examples in `templates/systemd/`; watcher helper in [`chief-ops`](https://github.com/nephilus/chief-ops); idle-pane backstop in [`hc-tidy`](https://github.com/nephilus/hc-tidy) |
| pstack evidence machinery | Evidence layer that turns completion claims into resolvable artifacts. | Every non-merge commit carries `Evidence:` lines. `enforce/evidence-check.mjs` checks commit ranges in strict mode and PR bodies, `capture-proof` renders terminal or visual proof, a pre-push gate reads `.pstack/evidence.yml`, `.github/workflows/evidence.yml` runs the same checks in CI, and `pull_request_template.md` fixes the mandatory sections. CI-only evidence is rejected; visual proof lives under `verification/artifacts/<run-id>/visual-proof/` with an `index.md`, and committed evidence lives under `verification/artifacts/<run-id>/`. | [`pstack-setup`](https://github.com/nephilus/pstack-setup), [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) |
| chief-ops workflow ledger and record-land | Slim workflow ledger at `$HOME/.local/state/chief-ops/state.json` with atomic writes and private modes, plus `record-land`. | `record-land` reads the merged PR and main CI through the forge, refuses mismatched or pending PRs, and updates the ledger in place; overrides require both an actor and a reason. The standing board at `$HOME/.local/state/omp-project-status/board.json` is read by `chief-ops project-update` and the deterministic `chief-ops handoff render` packet whose default note path is `MEMORY.md`. Rolling board history is `board-history.db`, SQLite on `node:sqlite` with no new dependency; every board mutation appends one row and prunes to the newest 100 events in the same transaction. | [`chief-ops`](https://github.com/nephilus/chief-ops), [`omp-project-status`](https://github.com/nephilus/omp-project-status) |
| GitHub forge and Actions | GitHub forge as the source of truth for the PR, merged SHA, CI state, and verifier verdict, with Actions running the evidence workflow. | Actions runs `.github/workflows/evidence.yml` for pull requests and pushes, invoking `evidence-check.mjs`. The Chief waits for workflow completion and re-queries the actual CI state before reporting it; a merge command that only queues a PR is not a merge, and the verified SHA must equal the merged SHA. | [`pstack-setup`](https://github.com/nephilus/pstack-setup), [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) |
| plain-file formats and audit | JSON, TOML, systemd user units using `%h`, and SQLite via `node:sqlite` as plain-file state and config, with no database server. | The board, workflow ledger, provider and permission templates, provenance metadata, worker registry, and systemd user units are files that can be diffed, reviewed, and audited. Formats are JSON (`templates/opencode/opencode.json`, `templates/opencode/cli.json`, `provenance.json`, `board.json`, `state.json`), TOML (`templates/agents/workers.toml`), systemd units (`templates/systemd/`), and `board-history.db`. `scripts/audit.sh` checks policy invariants, provenance references, secret hygiene, and sanitization on the repo tree. | [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) |

## Self-built tooling

The seven self-built repositories are the layers the Chief's operating loop is assembled from. This blueprint links to them rather than copying their implementation: the projects are generic, and the tooling set is the concrete part.

| Repo | Role | Loop steps it supports |
| --- | --- | --- |
| [`agent-sandbox`](https://github.com/nephilus/agent-sandbox) | nono sandbox profiles and worker shims for pi, omp, and agy, credgate credential proxy and ask-queue helper, `sudo-request`, worker registry and host scripts. | 2, 3, 4 |
| [`chief-ops`](https://github.com/nephilus/chief-ops) | Chief operating contract, `record-land` workflow ledger, dispatch gate, board render, `project-update`, deterministic handoff packet, `watch` helper, harness extensions. | 2, 6, 7 |
| [`pstack-setup`](https://github.com/nephilus/pstack-setup) | pstack install, evidence-check commit and PR gate, `capture-proof` helper, pre-push gate, PR template and CI evidence workflow, verification-skill scaffolding. | 1, 3, 4, 5 |
| [`omp-project-status`](https://github.com/nephilus/omp-project-status) | Standing board extension for the omp Chief, SQLite rolling board history, migration CLI. | 7 |
| [`opencode-project-status`](https://github.com/nephilus/opencode-project-status) | OpenCode board plugin and TUI status panel. | 7 |
| [`hc-tidy`](https://github.com/nephilus/hc-tidy) | Headless idle-pane tidy CLI and systemd timer examples for the pane cleanup backstop. | 7 |
| [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) | This blueprint: architecture and workflow docs, sanitized starter templates, audit script, provenance, verification skill. | 1, 4, 5 |

Loop step numbers match [Loop at a glance](#loop-at-a-glance). Step-level artifacts are in [docs/loop.md](docs/loop.md#tooling-map); the detailed repo ownership table is in [docs/architecture.md](docs/architecture.md#chief-support-tooling).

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
