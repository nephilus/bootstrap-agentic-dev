# Architecture

The setup separates four concerns that usually get mixed inside one agent session:

1. **Coordination** belongs to the Chief on the host.
2. **Implementation** belongs to fresh, sandboxed workers in repo worktrees.
3. **Credentials and approvals** belong to a local proxy and queue outside the sandbox.
4. **Durable facts** belong to layer repos, a board with rolling history, and a small workflow ledger.

The split lets workers run with broad local tool access while still lacking host write access, sudo, and secrets. It also keeps the Chief's context small enough to coordinate many work units without implementing them.

## Layers

| Layer | Runs where | Owns | Does not own |
| --- | --- | --- | --- |
| Chief orchestrator | Host, unsandboxed Pi TUI session (omp dormant fallback) | Plans, briefs, worker launches, worker-only watcher arming, ask-queue triage, read-only host inspection, doc/skill/config edits, PR review and merge, owner reports | Project code implementation, ad hoc privileged checks |
| Sandboxed worker fleet | Host, inside a nono profile, fresh per work unit | Repo edits, branch commits, root-free tests, evidence capture, PR body drafts | Host writes, sudo, secrets, profile changes, policy workarounds |
| credgate credential proxy + ask queue | Host daemon, local Unix socket | Credential injection on approved routes, hard-deny checks, ask request/answer files, hash-chained audit, denial hints | Executing privileged commands, storing credentials in worker environments |
| Multiplexer daemons (moshi/hc) | Host user services | Agent launch and task records, completion notifications, timers, worker-only watchers, pane inventory, teardown helpers | Repo state, workflow ledger, approval decisions |
| Board and ledger | Host files under `$HOME/.local/state` | Standing project rows (`board.json`), rolling board history (`board-history.db`), merged-PR and maintenance ledger (`chief-ops` state), overrides | Live agent facts, live session tasks |
| Layer repos | Git remotes | Implementation of each subsystem | The blueprint narrative in this repo |

## Chief orchestrator

The Chief is an unsandboxed TUI session on the host. The current runtime is Pi 1.10.0 in the role folder `$HOME/.moshi/chief`, with profile model `deepseek-flash` and thinking high. omp is a dormant fallback at `$HOME/.omp/profiles/chief` (`$HOME/.local/state/omp-chief/bin/omp`). Pi replaced omp for the Chief because omp's stop-time `todo.reminders` auto-continued the Chief up to three times with pending native todos, so the multiplexer hook only sent a short tail line. If omp is retried, set `todo.reminders: false`.

The Chief has host authority, so its job is coordination rather than implementation:

- Read the operating contract and verification skills before dispatching work.
- Run the repo-readiness gate and write a fresh-worker brief with a finish condition and evidence path.
- Resolve the worker from the registry, launch it through the multiplexer, record the handle and pane, and end the turn.
- Let the 30s ask-queue watcher run `ask-answer.sh auto` for routine deterministic triage, handle remaining asks with the ask-answer helper, and escalate only real trade-offs to the owner.
- Inspect host state read-only, make approved host changes through the sudo-request flow, and install centralised tooling once.
- Review builder and verifier reports, open or merge PRs after a fresh verifier passes, record the landing, tear down finished panes, stop worker-only watchers, and update the board.

Handoff and memory are not auto-loaded. After appointment, restart, compaction, or `/clear`, run `moshi-hook chief memory` and `moshi-hook chief tasks`, and read the standing board at `$HOME/.local/state/omp-project-status/board.json`.

Pi live-work tools are `TaskCreate`, `TaskUpdate`, and `TaskList`; the standing board lives in the rpiv-todo `todo`. Moshi work uses `moshi-hook chief tasks|agents|timers|read`, and `/chief-handoff` writes the compaction handoff.

Supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems). Worker harness selection comes from `$HOME/.agents/workers.toml`, whose default is `pi`; all three are resolved from the registry and launched inside the shared nono profile through their shims. agy follows the same nono profile and shim pattern as pi and is selected explicitly; the shared profile grants `$HOME/.config/antigravity` and a read-only `$HOME/.gemini` for agy's startup extension scan, agy stores its OAuth token in the file store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` because the sandbox has no keyring, and the agy shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set. Resolve the worker with `python3 $HOME/.agents/skills/chief-dispatch/scripts/workers.py resolve --role builder --project <repo>`. Explicit `--worker <name>` overrides `[projects]`, then `[roles]`, then `default`, and the selected worker's `agent` is the first argument to `moshi-hook chief launch <agent> <dir> "<brief>"`.

The Chief never implements project code. Every code change is delegated to a fresh worker so the author and the verifier are separate agents and the context that wrote the change is discardable.

## Host guidance and memory

- `$HOME/.agents/AGENTS.md` is a thin table of contents (about 4.9 KB, down from about 14.2 KB). Standing rules and the pstack block stay there; detail moved into `$HOME/.agents/docs/`: `howwework.md` (operating contract), `routing.md` (skill routing), `harness-pi-omp.md`, and `harness-opencode.md`.
- `$HOME/.moshi/chief/MEMORY.md` is the non-transactional layer (about 7.7 KB). It records why the machine and work run as they do, durable project context, and deferred items, and points at the board and `AGENTS.md`. Board snapshots, PR/SHA/CI status, and dated session logs do not belong there.
- `$HOME/.agents/docs/howwework.md` includes the worker-only watchers: `chief-ops watch start` on the first worker dispatch and `chief-ops watch stop` after the last worker is torn down.

## Sandboxed workers via nono profiles

Workers are fresh agents on pi (default), omp (MCP/goal/todo-heavy work), or agy (Antigravity CLI, for harder problems), launched in a repo worktree with a shared sandbox profile through their shims. The profile is deny-by-default for host state and secrets, with explicit grants for:

- the work tree and temporary directories;
- language package caches and tool configuration needed to run tests;
- read-only access to the repo trees, shared skills, and selected local runtime sockets;
- network access through the approval/proxy layer;
- selected environment variables required by the worker harness;
- for agy, `$HOME/.config/antigravity` (owner-approved OAuth/session store) and a read-only `$HOME/.gemini` for its startup extension scan, whose contents are only the already-granted subpaths plus the 0-byte `antigravity-unified-session` marker. The agy shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set so agy uses its file token store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified`; the keyring is unavailable in the sandbox.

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

The 30s `credgate ask-queue` watcher runs `ask-answer.sh auto`, which deterministically grants read-only non-secret reads allowlisted from `host/agent-profile.json`'s `filesystem.read` / `read_file` lists, denies secret and deny paths, non-read operations, writes outside `$WORKDIR` and `/tmp`, and unknown capabilities, and cards ambiguous reads or broad parent paths through the existing `card` path. The Chief still handles asks manually with the ask-answer helper (`pending`, `show`, `grant`, `deny`), and trade-offs go to the owner through a card. The queue is intentionally file-backed and local; there is no network path from a worker to the proxy's state or secrets.

Root commands are a separate queue. `sudo-request` records the exact argv for owner review and never executes it; after approval the Chief opens a visible `hc` pane for the owner to type the password. See [authority-model.md](authority-model.md).

## moshi/hc multiplexer daemons

The multiplexer layer keeps the Chief asynchronous:

- `moshi-hook chief launch <agent> <dir> "<task>"` starts a worker in a named pane and opens a task record. The worker registry resolves `<agent>`.
- Completion notifications wake the Chief; the Chief does not poll, sleep, or wait in a loop.
- Timers and reminders use the same daemon instead of background shell loops.
- `hc` inventories panes. Teardown is explicit: `hc kill <pane>` then `hc rm <pane>` for a finished builder or verifier pane after the unit lands and the live task closes.
- A tidy CLI on a user timer is the backstop for idle panes, not the primary teardown path. It proves continuous idle time, checks identity immediately before closing, and respects a memory guard.
- `chief-ops watch start|stop` arms and cancels the two worker-only Moshi watchers: `credgate ask-queue` every 30s with label `credgate ask-queue` (it runs `ask-answer.sh auto`), and `nono policy requests` every 1m with label `nono policy requests`. Arming is label-idempotent and defaults to a `--for 2h` expiry fallback so a missed stop lapses. Start on the first worker dispatch and stop after the last worker is torn down. No worker means no watcher, and these two are not armed by hand with a 24h window. Earlier versions ran both checks for 24h regardless of activity and woke the Chief while idle.

These daemons hold live agent facts (panes, sessions, running tasks). They do not hold repo facts or workflow state.

## Board and ledger

Four stores hold different facts:

- **Standing board** (`$HOME/.local/state/omp-project-status/board.json`): one row per standing project plus one operations row. Each project row has a subject `<project>: concise current state` and a description with `Status:`, `Blockers:`, and `Next:` lines. It is updated in place and is read by `chief-ops board render`, `chief-ops project-update`, and the handoff packet.
- **Rolling board history** (`$HOME/.local/state/omp-project-status/board-history.db`, SQLite, adjacent to `board.json`): built on Node's `node:sqlite` with no new dependency. Every board mutation appends one row, and the same transaction prunes history to the newest 100 events. The board no longer lives in `state.board` and events are no longer written to `events.jsonl`; both are removed.
- **Workflow ledger** (`$HOME/.local/state/chief-ops/state.json`): slimmed, with no board and no `events.jsonl`. It holds the merged PR number and SHA, maintenance cadence and outcomes, pending user-visible PRs, and override records. `record-land` reads the merged PR and CI facts through the forge and updates the ledger in place. `chief-ops state validate` validates it.
- **Live task records**: owned by the multiplexer or harness for active work units, verifiers, and timers. Completed work is deleted from live tasks after landing.

`chief-ops handoff render` and the board renderers read the single standing `board.json`; the default note path is `MEMORY.md`.

The board is a projection. The ledger is the local source of truth for landing and maintenance facts. The forge remains the source of truth for merged PRs, SHAs, CI, and verifier verdicts.

### Daily review

The daily 09:00 Chief review (`$HOME/.moshi/chief/DAILY-REVIEW.md`) writes `$HOME/.moshi/chief/reviews/<YYYY-MM-DD>.md`, cleans the standing board to exactly one pending row per standing project plus one reminders row, and rationalizes `MEMORY.md`. The note holds the why/how layer only: no board snapshots, PR/SHA/CI status, or dated session logs.

## Chief support tooling

The self-built Chief support tooling is a coherent set of repositories. Each repo owns one part of the operating loop, and the Chief consumes them through the contracts documented here. The blueprint stays project-generic and links to the tooling rather than copying its implementation.

| Tooling repo | What it provides to the Chief |
| --- | --- |
| [`agent-sandbox`](https://github.com/nephilus/agent-sandbox) | nono sandbox profiles and worker shims, credgate credential proxy and ask-queue helper, `sudo-request`, worker registry and host scripts. |
| [`chief-ops`](https://github.com/nephilus/chief-ops) | Chief operating contract, `record-land` workflow ledger, dispatch gate, board render, `project-update`, deterministic handoff packet, `watch` worker-only watcher helper, harness extensions. |
| [`pstack-setup`](https://github.com/nephilus/pstack-setup) | pstack install, evidence-check commit/PR gate, `capture-proof` visual-proof helper, pre-push gate, PR template and CI evidence workflow, verification-skill scaffolding. |
| [`omp-project-status`](https://github.com/nephilus/omp-project-status) | Standing board extension for the omp Chief, SQLite rolling board history, migration CLI. |
| [`opencode-project-status`](https://github.com/nephilus/opencode-project-status) | OpenCode board plugin and TUI status panel. |
| [`hc-tidy`](https://github.com/nephilus/hc-tidy) | Headless idle-pane tidy CLI and systemd timer examples for the pane cleanup backstop. |
| [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) | This blueprint: architecture and workflow docs, sanitized starter templates, audit script, provenance, and verification skill. |

## Layer repos

The layer repos are the same set as [Chief support tooling](#chief-support-tooling), which is the detailed repo-by-repo ownership table. [`README.md`](../README.md#self-built-tooling) carries the condensed overview table and [`docs/loop.md`](loop.md#tooling-map) maps each loop step to those repos and the artifact or state it produces.

## Work-unit data flow

1. Chief checks the repo-readiness gate and records PASS.
2. Chief resolves a worker, starts the worker-only watchers on the first dispatch (`chief-ops watch start`), and launches the worker with a brief naming the finish condition, evidence path, verification skill, and safety bounds.
3. Worker runs in a nono profile on a branch in a worktree. Out-of-grant requests go to credgate; the Chief triages routine asks, and the owner is consulted only for trade-offs.
4. Worker commits with resolvable `Evidence:` lines, opens no merge itself, and writes a report under `verification/artifacts/`.
5. A fresh verifier runs the repo verification skill, checks the commits and evidence, and makes a report-only commit with its verdict.
6. Chief ensures PR CI is green, merges the verified run, records the landing in the ledger, tears down finished panes, stops the worker-only watchers once the last worker is gone (`chief-ops watch stop`), and updates the board row.

## Why this shape

- **Fresh workers beat long-lived sessions.** Context drift is discarded instead of argued with, and the verifier never shares the author's assumptions.
- **Sandbox plus credential proxy beats prompt-level trust.** The worker cannot read secrets it was never granted, and a denial cannot be talked around.
- **Hard denies beat prose for destructive actions.** `git push`, `git commit`, `rm`, and `sudo` are denied in tool policy; the worker commits through its sandbox-safe path or asks, and merge authority stays with the Chief.
- **Mechanical evidence gates beat reminders.** Every commit and PR carries resolvable evidence, visual proof, and a verifier verdict, so "done" without an artifact fails CI.
- **Separate stores beat one giant state file.** Live agent facts, standing board rows and their rolling history, and workflow ledger facts have different owners and update cadences.
