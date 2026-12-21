# Architecture

The setup separates four concerns that usually get mixed inside one agent session:

1. **Coordination** belongs to the Chief on the host.
2. **Implementation** belongs to fresh, sandboxed workers in repo worktrees.
3. **Credentials and approvals** belong to a local proxy and queue outside the sandbox.
4. **Durable facts** belong to layer repos, a file-backed board, and a small workflow ledger.

The split lets workers run with broad local tool access while still lacking host write access, sudo, and secrets. It also keeps the Chief's context small enough to coordinate many work units without implementing them.

## Layers

| Layer | Runs where | Owns | Does not own |
| --- | --- | --- | --- |
| Chief orchestrator | Host, unsandboxed TUI session | Plans, briefs, worker launches, ask-queue triage, read-only host inspection, doc/skill/config edits, PR review and merge, owner reports | Project code implementation, ad hoc privileged checks |
| Sandboxed worker fleet | Host, inside a nono profile, fresh per work unit | Repo edits, branch commits, root-free tests, evidence capture, PR body drafts | Host writes, sudo, secrets, profile changes, policy workarounds |
| credgate credential proxy + ask queue | Host daemon, local Unix socket | Credential injection on approved routes, hard-deny checks, ask request/answer files, hash-chained audit, denial hints | Executing privileged commands, storing credentials in worker environments |
| Multiplexer daemons (moshi/hc) | Host user services | Agent launch and task records, completion notifications, timers, pane inventory, teardown helpers | Repo state, workflow ledger, approval decisions |
| Board and ledger | Host files under `$HOME/.local/state` | Standing project rows (`board.json`), merged-PR and maintenance ledger (`chief-ops`), append-only events | Live agent facts, live session tasks |
| Layer repos | Git remotes | Implementation of each subsystem | The blueprint narrative in this repo |

## Chief orchestrator

The Chief is an unsandboxed TUI session on the host. It has host authority, so its job is coordination rather than implementation:

- Read the operating contract and verification skills before dispatching work.
- Run the repo-readiness gate and write a fresh-worker brief with a finish condition and evidence path.
- Resolve the worker from the registry, launch it through the multiplexer, record the handle and pane, and end the turn.
- Triage routine ask-queue requests with the ask-answer helper; escalate only real trade-offs to the owner.
- Inspect host state read-only, make approved host changes through the sudo-request flow, and install centralised tooling once.
- Review builder and verifier reports, open or merge PRs after a fresh verifier passes, record the landing, tear down finished panes, and update the board.

The Chief never implements project code. Every code change is delegated to a fresh worker so the author and the verifier are separate agents and the context that wrote the change is discardable.

## Sandboxed workers via nono profiles

Workers are fresh agents launched in a repo worktree with a shared sandbox profile. The profile is deny-by-default for host state and secrets, with explicit grants for:

- the work tree and temporary directories;
- language package caches and tool configuration needed to run tests;
- read-only access to the repo trees, shared skills, and selected local runtime sockets;
- network access through the approval/proxy layer;
- selected environment variables required by the worker harness.

The profile does **not** grant the whole home directory. Sandbox filesystem rules cannot carve denies out of a granted parent, so a broad parent grant would expose denied paths such as keyrings, proxy state, and agent state. Narrow grants keep those paths unreachable.

Workers run root-free checks, write evidence under `verification/artifacts/`, and commit on a branch. They never run installers, never invoke `sudo`, and never try to widen the profile. A denial is reported to the Chief with the exact command, error, and sandbox diagnostic; the Chief owns ordinary profile changes.

## credgate credential injection and ask queue

`credgate` is a local approval bridge. When a boxed worker reaches outside its profile grant, the sandbox approval backend sends the request to a local Unix socket. The bridge:

- checks hard-denied paths and policy rules before any asker runs;
- injects credentials for approved upstream routes so the worker never holds provider keys or connector tokens;
- writes out-of-grant asks to a mode-0700 queue directory as mode-0600 request files with a deadline (ten minutes by default);
- polls for an answer file, where missing, malformed, or expired answers deny;
- appends each decision to a hash-chained audit log;
- can append a denied-decision hint so the worker sees the owner-supplied denial reason without exposing the audit log.

The Chief triages routine requests with the ask-answer helper (`pending`, `show`, `grant`, `deny`). Trade-offs go to the owner through a card. The queue is intentionally file-backed and local; there is no network path from a worker to the proxy's state or secrets.

Root commands are a separate queue. `sudo-request` records the exact argv for owner review and never executes it. See [authority-model.md](authority-model.md).

## moshi/hc multiplexer daemons

The multiplexer layer keeps the Chief asynchronous:

- `moshi-hook chief launch <agent> <dir> "<task>"` starts a worker in a named pane and opens a task record. The worker registry resolves `<agent>`.
- Completion notifications wake the Chief; the Chief does not poll, sleep, or wait in a loop.
- Timers and reminders use the same daemon instead of background shell loops.
- `hc` inventories panes. Teardown is explicit: `hc kill <pane>` then `hc rm <pane>` for a finished builder or verifier pane after the unit lands and the live task closes.
- A tidy CLI on a user timer is the backstop for idle panes, not the primary teardown path. It proves continuous idle time, checks identity immediately before closing, and respects a memory guard.

These daemons hold live agent facts (panes, sessions, running tasks). They do not hold repo facts or workflow state.

## Board and ledger

Three stores hold different facts:

- **Standing board** (`board.json`): one row per standing project plus one operations row. Each project row has a subject `<Project>: concise current state` and a description with `Status:`, `Blockers:`, and `Next:` lines. It is updated in place and is the source for owner-facing project updates.
- **Workflow ledger** (`chief-ops` state under `$HOME/.local/state/chief-ops/`): merged PR number and SHA, maintenance cadence and outcomes, pending user-visible PRs, override records, and append-only events. `record-land` reads the merged PR and CI facts through the forge, then writes the ledger atomically with private modes.
- **Live task records**: owned by the multiplexer or harness for active work units, verifiers, and timers. Completed work is deleted from live tasks after landing.

The board is a projection. The ledger is the local source of truth for landing and maintenance facts. The forge remains the source of truth for merged PRs, SHAs, CI, and verifier verdicts.

## Layer repos

| Repo | What it owns |
| --- | --- |
| `agent-sandbox` | Shared nono profile, worker shims, credgate proxy and policy, ask-answer helper, `sudo-request`, root helpers, authority and sandbox docs. |
| `chief-ops` | Chief operating contract, workflow ledger, `record-land`, dispatch gate, board render, project-update renderer, deterministic handoff packet and harness extensions. |
| `pstack-setup` | pstack install, `evidence-check.mjs`, `capture-proof`, pre-push gate, PR template and CI evidence workflow, verification-skill examples. |
| `omp-project-status` | omp board extension, migration CLI, and Chief pilot tooling. |
| `opencode-project-status` | OpenCode board plugin and TUI status panel. |
| `hc-tidy` | Headless idle-pane tidy CLI and systemd timer examples. |
| `bootstrap-agentic-dev` (this repo) | Blueprint docs, sanitized starter templates, audit script, provenance, and this repo's verification skill. |

## Work-unit data flow

1. Chief checks the repo-readiness gate and records PASS.
2. Chief resolves a worker and launches it with a brief naming the finish condition, evidence path, verification skill, and safety bounds.
3. Worker runs in a nono profile on a branch in a worktree. Out-of-grant requests go to credgate; the Chief triages routine asks, and the owner is consulted only for trade-offs.
4. Worker commits with resolvable `Evidence:` lines, opens no merge itself, and writes a report under `verification/artifacts/`.
5. A fresh verifier runs the repo verification skill, checks the commits and evidence, and makes a report-only commit with its verdict.
6. Chief ensures PR CI is green, merges the verified run, records the landing in the ledger, tears down finished panes, and updates the board row.

## Why this shape

- **Fresh workers beat long-lived sessions.** Context drift is discarded instead of argued with, and the verifier never shares the author's assumptions.
- **Sandbox plus credential proxy beats prompt-level trust.** The worker cannot read secrets it was never granted, and a denial cannot be talked around.
- **Hard denies beat prose for destructive actions.** `git push`, `git commit`, `rm`, and `sudo` are denied in tool policy; the worker commits through its sandbox-safe path or asks, and merge authority stays with the Chief.
- **Mechanical evidence gates beat reminders.** Every commit and PR carries resolvable evidence, visual proof, and a verifier verdict, so "done" without an artifact fails CI.
- **Separate stores beat one giant state file.** Live agent facts, standing board rows, and workflow ledger facts have different owners and update cadences.
