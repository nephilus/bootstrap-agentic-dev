# The agentic development loop

This blueprint is organized around one loop: an owner brief or issue becomes a verified, merged change, recorded in the ledger and reflected on the standing board, before the next unit starts. The unsandboxed Chief coordinates on the host. Each work unit gets a fresh sandboxed worker, then a separate fresh verifier, and no unit lands without mechanical evidence.

Placeholders in this page are project-generic: `<project>`, `<repo>`, `<run-id>`, and `<app>` stand for the real local names.

## Loop diagram

```text
Owner brief / issue
     |  (standing rules: AGENTS.md thin TOC + $HOME/.agents/docs/*, MEMORY.md)
     v
[1] Triage + readiness gate --- chief-dispatch skill, check-repo-ready.sh, repo verify skill
     v
[2] Fresh worker brief + launch -- workers.toml registry, moshi-hook chief launch, pi/omp/agy workers
     v
[3] Implement in a nono sandbox -- nono profile, credgate proxy + ask queue, sudo-request, watch start
     v
[4] Evidence + independent verifier -- fresh verifier agent, verify-<app> harness, capture-proof, evidence gate
     v
[5] PR + CI gates -- evidence-check.mjs (commit + PR), GitHub Actions workflow, pull_request_template
     v
[6] Merge + record-land -- chief-ops record-land, state.json ledger, board.json + board-history.db
     v
[7] Teardown + board update -- hc kill/rm, hc-tidy backstop, chief-ops watch stop, project-update, handoff render
     v
Next unit / daily 09:00 review (DAILY-REVIEW.md, board cleanup, MEMORY.md rationalization)
```

The step-by-step detail is in [workflow.md](workflow.md). This page shows the whole loop, the tooling that owns each step, and the core technologies underneath it.

## Loop steps

### 1. Triage and readiness gate

**Action.** Read the owner brief or issue against the standing rules: `AGENTS.md` is a thin table of contents pointing at `$HOME/.agents/docs/*`, and `$HOME/.moshi/chief/MEMORY.md` carries durable why/how context. Run the repo-readiness gate before any implementation, verification, or shipping work, and record PASS in the live task. If the gate fails, bootstrapping the missing scaffolding is part of the work unit.

**Command or contract.**

```sh
$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh <repo>
$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh <repo> --ship
```

The gate requires `.pstack/evidence.yml` with `strict: true`, executable `enforce/evidence-check.mjs`, `.github/workflows/evidence.yml` invoking `evidence-check.mjs`, `.github/pull_request_template.md` with the mandatory pstack sections (`Finish condition`, `Verification` or `Evidence`, `Visual proof`, `Independent verifier`, `Deferrals`), and `.agents/skills/verify-<app>/SKILL.md` with `Launch`, `Doctor`, `Drive`, `Evidence`, `Cleanup`, and `Helpers` sections, a `features/` map with `README.md` and at least one feature file, and a helper under `scripts/`.

**Tooling owner.** The chief-dispatch skill and `check-repo-ready.sh` ship in [`pstack-setup`](https://github.com/nephilus/pstack-setup). The repo verification skill shape is documented in this repo, [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev).

**State read and written.** Reads the repo scaffolding, the verification skill tree, `AGENTS.md`, `$HOME/.agents/docs/*`, and `MEMORY.md`. Writes the readiness PASS into the live task record, and any missing evidence or verification scaffolding into the repo when bootstrapping is part of the unit.

### 2. Fresh worker brief and launch

**Action.** Write a fresh-worker brief that states the finish condition, artifact path under `verification/artifacts/<run-id>/`, verification skill and affected feature files, scope, safety bounds, and reply format. Its first two lines direct the worker to read the pstack `worker.md` and `SKILL.md` before any work. Resolve the worker from the registry, launch it in a named pane, arm the worker-only watchers on the first dispatch, record the handle and pane in the live task, and end the turn.

**Command or contract.**

```sh
python3 $HOME/.agents/skills/chief-dispatch/scripts/workers.py resolve --role builder --project <repo>
moshi-hook chief launch <agent> <dir> "<brief>"
chief-ops watch start
```

Resolution order is explicit `--worker <name>` override, then `[projects]`, then `[roles]`, then `default` in `$HOME/.agents/workers.toml`. The selected worker's `agent` field is the first argument to `moshi-hook chief launch`. Completion notifications wake the Chief, so the Chief does not poll, sleep, or wait in a loop.

**Tooling owner.** The worker registry and worker shims live in [`agent-sandbox`](https://github.com/nephilus/agent-sandbox). The watcher helper lives in [`chief-ops`](https://github.com/nephilus/chief-ops). Supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems). All three are resolved from `$HOME/.agents/workers.toml`, launched inside the shared nono profile through their shims, and started with `moshi-hook`. agy uses the same nono profile and shim pattern as pi and is selected explicitly. The shared profile grants `$HOME/.config/antigravity` (owner-approved agy OAuth/session store) and a read-only `$HOME/.gemini` for agy's startup extension scan; agy stores its OAuth token in the file store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` because the sandbox has no keyring, and the agy shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set.

**State read and written.** Reads `$HOME/.agents/workers.toml`, `AGENTS.md`, `$HOME/.agents/docs/*`, `MEMORY.md`, and the standing board context. Writes the live task record (finish condition, selected worker, agent handle, pane), the worker pane under the multiplexer, and the worker-only watcher state.

### 3. Implement in a nono sandbox

**Action.** The worker edits files in a repo worktree, runs root-free tests and checks, writes evidence under `verification/artifacts/<run-id>/`, and commits on a branch. It never runs installers, never invokes `sudo`, never widens the profile, and never merges. Out-of-grant requests go to the credential proxy and ask queue. A genuinely privileged command is queued with `sudo-request`. The Chief triages routine asks and consults the owner only for real trade-offs.

**Command or contract.**

```sh
sudo-request request --reason "<why>" -- <argv...>
ask-answer.sh auto [--dry-run]   # run by the 30s credgate ask-queue watcher
ask-answer.sh pending
ask-answer.sh show <id>
ask-answer.sh grant <id> [reason]
ask-answer.sh deny <id> [reason]
```

The 30s `credgate ask-queue` watcher runs `ask-answer.sh auto`, which deterministically grants read-only non-secret reads allowlisted from `host/agent-profile.json`'s `filesystem.read` / `read_file` lists, denies secret and deny paths, non-read operations, writes outside `$WORKDIR` and `/tmp`, and unknown capabilities, and cards ambiguous reads or broad parent paths through the existing `card` path. The Chief still uses `pending`, `show`, `grant`, `deny`, and `card` manually.

The nono profile is deny-by-default with narrow grants for the worktree, temporary directories, package caches, read-only repo and skill paths, selected runtime sockets, proxy-mediated network, and required worker environment variables. Every commit carries resolvable `Evidence:` lines.

**Tooling owner.** The nono profile, worker shims, credgate proxy and policy, `ask-answer.sh`, and `sudo-request` live in [`agent-sandbox`](https://github.com/nephilus/agent-sandbox). The 30s watcher that runs `ask-answer.sh auto` is armed by [`chief-ops`](https://github.com/nephilus/chief-ops) `watch start`. The evidence helpers used inside the sandbox ship in [`pstack-setup`](https://github.com/nephilus/pstack-setup).

**State read and written.** Reads the worktree and repo files, read-only skill and cache paths, and the ask-answer files. Writes branch commits, evidence logs and artifacts under `verification/artifacts/<run-id>/`, mode-0600 ask request files in a mode-0700 queue directory, hash-chained credgate audit rows, and `sudo-request` request records. It does not write host state, secrets, or the workflow ledger.

### 4. Evidence and independent verifier

**Action.** The worker finishes with a report and `Evidence:` commit lines. The Chief resolves and launches a fresh verifier that did not write the change. The verifier runs the repo verification skill end to end, checks the feature map and affected feature files, checks commit `Evidence:` lines and committed artifacts, and checks the diff against the brief. It is read-only except for one report-only commit under `verification/artifacts/<run-id>/verifier-report.md` containing its verdict.

**Command or contract.**

```sh
python3 $HOME/.agents/skills/chief-dispatch/scripts/workers.py resolve --role verifier --project <repo>
moshi-hook chief launch <agent> <dir> "<brief>"
VERIFY_RUN_ID=<run-id> bash .agents/skills/verify-<app>/scripts/verify.sh launch
VERIFY_RUN_ID=<run-id> bash .agents/skills/verify-<app>/scripts/verify.sh doctor
VERIFY_RUN_ID=<run-id> bash .agents/skills/verify-<app>/scripts/verify.sh drive all
VERIFY_RUN_ID=<run-id> bash .agents/skills/verify-<app>/scripts/verify.sh cleanup
VERIFY_RUN_ID=<run-id> bash .agents/skills/verify-<app>/scripts/verify.sh proof
node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict
```

The verifier records `verdict: PASS|FAIL` in the PR `## Independent verifier` section with the report path. Only a PASS from that fresh agent counts. Green CI and bot approvals are not verdicts.

**Tooling owner.** The evidence gate, `capture-proof` visual-proof helper, pre-push gate, and verification-skill scaffolding ship in [`pstack-setup`](https://github.com/nephilus/pstack-setup). This repo's runnable verification skill, feature map, and proof harness live in [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev). The fresh verifier runs as a nono-boxed worker from [`agent-sandbox`](https://github.com/nephilus/agent-sandbox).

**State read and written.** Reads the branch commits, diff, feature map, verification skill, evidence artifacts, and commit evidence lines. Writes its launch, doctor, drive, cleanup, and proof logs plus visual proof under `verification/artifacts/<run-id>/`, and commits only `verification/artifacts/<run-id>/verifier-report.md`.

### 5. PR and CI gates

**Action.** Open the PR ready for review, never as a draft, with title `type(scope): subject` and a body of at most 40 lines using the ordered headings `Why`, `What changed`, `Scope`, `Tradeoffs`, `Blast Radius`, `Verification`, plus the pstack mandatory sections. Run the local commit and PR evidence gates before pushing. The GitHub Actions workflow runs the same gates on pull requests and pushed commits. Wait for the workflow result by notification or a timed check, then re-query actual CI state before reporting it.

**Command or contract.**

```sh
node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict
node enforce/evidence-check.mjs pr --repo . --body /tmp/pr-body.md
```

The PR body must include at least one resolvable `artifact:`, `command:`, or local `visual:` item, a `## Visual proof` section naming a local visual file and `index.md`, `## Independent verifier` with `verdict: pass`, and `## Deferrals`. CI alone is rejected as evidence. The verified SHA must equal the merged SHA.

**Tooling owner.** `evidence-check.mjs`, the pre-push gate, `pull_request_template.md`, and the CI evidence workflow ship in [`pstack-setup`](https://github.com/nephilus/pstack-setup). This blueprint repo carries the same `.pstack/evidence.yml`, `enforce/evidence-check.mjs`, `.github/workflows/evidence.yml`, and `.github/pull_request_template.md` shape in [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev).

**State read and written.** Reads the branch tree, commit messages, PR body, and GitHub Actions run state. Writes the PR body and status, and the CI evidence check results on the pull request and push events.

### 6. Merge and record-land

**Action.** The Chief merges only after the fresh verifier has PASSed and PR CI is green, confirming the verified SHA matches the merged SHA and reading the PR back after merge. Then the Chief records the landing through the workflow ledger.

**Command or contract.**

```sh
chief-ops record-land --repo <path> --pr <number> --user-visible <yes|no>
chief-ops state validate
```

`record-land` reads the merged PR and successful main CI through the forge, refuses mismatched or pending PRs, and updates the slim ledger in place. Overrides require both an override actor and an override reason. There is no `events.jsonl` and no board inside the ledger.

**Tooling owner.** `record-land`, the slim workflow ledger, and ledger validation live in [`chief-ops`](https://github.com/nephilus/chief-ops).

**State read and written.** Reads the merged PR, merged SHA, and main CI result from the GitHub forge. Writes `$HOME/.local/state/chief-ops/state.json` atomically with private modes, holding the merged PR number and SHA, maintenance cadence and outcomes, pending user-visible PRs, and override records. It does not reset maintenance outcomes.

### 7. Teardown and board update

**Action.** Once the unit has landed and its live task is closed, the Chief closes that unit's finished builder and verifier panes explicitly, then stops the worker-only watchers after the last worker is torn down. The standing board row is updated in the same turn as every handoff, launch, agent report, verifier verdict, merge, or timer change. The board is a projection; the ledger is the local source of truth for landing and maintenance facts, and the forge remains the source of truth for merged PRs, SHAs, CI, and verifier verdicts.

**Command or contract.**

```sh
hc kill <pane>
hc rm <pane>
chief-ops watch stop
chief-ops project-update
chief-ops handoff render
```

A board row has subject `<project>: <concise current state>` and a description with `Status:`, `Blockers:`, and `Next:` lines. The board holds one pending row per standing project plus one operations row, with `Blockers: none` written explicitly when clear. Finished panes are closed directly; the `hc-tidy` timer is the backstop for idle panes, not the primary teardown path.

**Tooling owner.** `hc` pane inventory and teardown come from the multiplexer layer; the idle-pane backstop CLI and systemd timer examples live in [`hc-tidy`](https://github.com/nephilus/hc-tidy). `watch stop`, `project-update`, and `handoff render` live in [`chief-ops`](https://github.com/nephilus/chief-ops). The standing board view and rolling history live in [`omp-project-status`](https://github.com/nephilus/omp-project-status) and [`opencode-project-status`](https://github.com/nephilus/opencode-project-status). Systemd unit examples live in this repo's `templates/systemd/`.

**State read and written.** Reads pane inventory and live task state, and the standing `board.json`. Writes pane removal, stopped watcher state, the updated `$HOME/.local/state/omp-project-status/board.json`, and a new row in `$HOME/.local/state/omp-project-status/board-history.db` with the same transaction pruning history to the newest 100 events. `chief-ops handoff render` emits the deterministic handoff packet and defaults its note path to `MEMORY.md`.

### Next unit and daily review

The loop returns to step 1 for the next unit with updated board, ledger, and memory context. The daily 09:00 Chief review (`$HOME/.moshi/chief/DAILY-REVIEW.md`) writes `$HOME/.moshi/chief/reviews/<YYYY-MM-DD>.md`, cleans the standing board to exactly one pending row per standing project plus one reminders row, and rationalizes `MEMORY.md` as the why/how note only. The note carries no board snapshots, PR/SHA/CI status, or dated session logs.

## Core technologies

The [README](../README.md#core-technologies) carries the condensed table; this section keeps the full detail.

- **nono sandbox and OS-level sandbox profiles.** Workers run inside nono with the shared profile from [`agent-sandbox`](https://github.com/nephilus/agent-sandbox). The profile is deny-by-default for host state and secrets, uses seccomp-notify interception for out-of-grant requests, and keeps host writes, sudo, and secrets inaccessible. The profile does not grant the whole home directory because sandbox filesystem rules cannot carve denies out of a granted parent, so narrow grants keep keyrings, proxy state, and agent state unreachable.
- **credgate credential proxy and ask queue.** `credgate` is a local Unix-socket approval bridge. It checks hard-denied paths and policy rules before any asker runs, injects credentials for approved upstream routes so workers never hold provider keys or connector tokens, and writes out-of-grant asks to a mode-0700 queue directory as mode-0600 request files with a ten-minute deadline. Missing, malformed, or expired answers deny. Every decision is appended to a hash-chained audit log, and a denied-decision hint can surface the denial reason to the worker. The 30s `credgate ask-queue` watcher runs `ask-answer.sh auto`, which deterministically grants read-only non-secret reads allowlisted from `host/agent-profile.json`'s `filesystem.read` / `read_file` lists, denies secret and deny paths, non-read operations, writes outside `$WORKDIR` and `/tmp`, and unknown capabilities, and cards ambiguous reads or broad parent paths. The Chief still triages manually with `ask-answer.sh pending`, `show`, `grant`, and `deny`, and uses `card` only for a trade-off. `sudo-request` records the exact privileged argv for owner review and never executes it or calls `sudo`.
- **Pi, omp, and agy worker harnesses and the Chief runtime.** Supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems). All are resolved from the registry in `$HOME/.agents/workers.toml` and launched inside the shared nono profile through their shims; agy uses the same nono profile and shim pattern as pi and is selected explicitly; the shared profile grants `$HOME/.config/antigravity` and a read-only `$HOME/.gemini` for agy's startup extension scan, agy keeps its OAuth token in the file store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` because the sandbox has no keyring, and the agy shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set. Pi runs a fresh agent per work unit with a brief-first launch. Fresh agents discard context drift and keep the author and verifier separate. The Chief runs Pi 1.10.0 in `$HOME/.moshi/chief` with profile model `deepseek-flash` and thinking high; omp at `$HOME/.omp/profiles/chief` is the dormant fallback. Handoff and memory are not auto-loaded: after appointment, restart, compaction, or `/clear`, run `moshi-hook chief memory` and `moshi-hook chief tasks` and read the standing board.
- **Moshi, moshi-hook, and hc multiplexer daemons.** The multiplexer keeps the Chief asynchronous. `moshi-hook chief launch <agent> <dir> "<brief>"` starts a worker in a named pane and opens a task record; completion notifications wake the Chief; timers and reminders use the same daemon. `chief-ops watch start|stop` arms and cancels the two worker-only watchers (`credgate ask-queue` every 30s and `nono policy requests` every 1m) with a label-idempotent arm and a default `--for 2h` expiry fallback. `hc` inventories panes, and teardown is explicit with `hc kill <pane>` then `hc rm <pane>`. The daemons run as systemd user units and hold live agent facts only, not repo facts or workflow state.
- **pstack evidence machinery.** The evidence layer turns completion claims into resolvable artifacts. Every non-merge commit carries `Evidence:` lines, `enforce/evidence-check.mjs` checks both commit ranges in strict mode and PR bodies, `capture-proof` renders terminal or visual proof, a pre-push gate reads `.pstack/evidence.yml`, `.github/workflows/evidence.yml` runs the same checks in CI, and `pull_request_template.md` fixes the mandatory sections. CI-only evidence is rejected; visual proof lives under `verification/artifacts/<run-id>/visual-proof/` with an `index.md`, and committed evidence lives under `verification/artifacts/<run-id>/`.
- **chief-ops workflow ledger and record-land.** `chief-ops` owns the slim workflow ledger at `$HOME/.local/state/chief-ops/state.json` with atomic writes and private modes; overrides require both an actor and a reason. `record-land` reads the merged PR and main CI through the forge and refuses mismatched or pending PRs. The standing board is `$HOME/.local/state/omp-project-status/board.json`, read by `chief-ops project-update` and the deterministic `chief-ops handoff render` packet, whose default note path is `MEMORY.md`. Rolling board history is `board-history.db`, SQLite built on Node's `node:sqlite` with no new dependency; every board mutation appends one row and prunes to the newest 100 events in the same transaction.
- **GitHub forge and Actions.** GitHub is the source of truth for the PR, merged SHA, CI state, and verifier verdict recorded in the PR. Actions runs `.github/workflows/evidence.yml` for pull requests and pushes, invoking `evidence-check.mjs`. The Chief waits for workflow completion and re-queries the actual CI state before reporting it; a merge command that only queues a PR is not a merge, and the verified SHA must equal the merged SHA.
- **JSON, TOML, systemd, and SQLite as plain-file state and config.** There is no database server. The board, workflow ledger, provider and permission templates, provenance metadata, worker registry, and systemd user units are files that can be diffed, reviewed, and audited. Formats are JSON (`templates/opencode/opencode.json`, `templates/opencode/cli.json`, `provenance.json`, `board.json`, `state.json`), TOML (`templates/agents/workers.toml`), systemd user units using `%h` (`templates/systemd/`), and SQLite via `node:sqlite` for `board-history.db`. `scripts/audit.sh` checks the policy invariants, provenance references, secret hygiene, and sanitization on the repo tree.

## Tooling map

The self-built tooling is seven repositories. Each row maps a loop step to the repo that owns its tooling and the artifact or state that step produces. The condensed repo-by-repo overview is in the [README](../README.md#self-built-tooling); the detailed role list is in [architecture.md](architecture.md#chief-support-tooling).

| Loop step | Tooling repo | Artifact or state produced |
| --- | --- | --- |
| 1. Triage and readiness gate | [`pstack-setup`](https://github.com/nephilus/pstack-setup), [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) | Readiness PASS in the live task; `.pstack/evidence.yml`, `enforce/evidence-check.mjs`, evidence workflow, PR template, and `verify-<app>` scaffolding; repo audit and verification skill contract |
| 2. Fresh brief and launch | [`agent-sandbox`](https://github.com/nephilus/agent-sandbox), [`chief-ops`](https://github.com/nephilus/chief-ops) | Resolved worker from `workers.toml` and its sandbox shim (pi, omp, or agy); named worker pane and task record via `moshi-hook`; armed worker-only watchers from `chief-ops watch start` |
| 3. Implement in a nono sandbox | [`agent-sandbox`](https://github.com/nephilus/agent-sandbox), [`pstack-setup`](https://github.com/nephilus/pstack-setup) | Branch commits and `Evidence:` lines; evidence logs under `verification/artifacts/<run-id>/`; ask request and answer files plus hash-chained credgate audit rows; `sudo-request` records; `capture-proof` output |
| 4. Evidence and independent verifier | [`pstack-setup`](https://github.com/nephilus/pstack-setup), [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev), [`agent-sandbox`](https://github.com/nephilus/agent-sandbox) | Fresh verifier run logs, `assertions.log`, `steps.tsv`, `report.md`, `visual-proof/index.md` and PNG under `verification/artifacts/<run-id>/`; report-only commit `verification/artifacts/<run-id>/verifier-report.md`; `evidence-check.mjs commits --strict` output |
| 5. PR and CI gates | [`pstack-setup`](https://github.com/nephilus/pstack-setup), [`bootstrap-agentic-dev`](https://github.com/nephilus/bootstrap-agentic-dev) | Validated PR body with `artifact:`, `command:`, and `visual:` items; visual-proof index; `evidence OK` from the PR gate; GitHub Actions evidence workflow results |
| 6. Merge and record-land | [`chief-ops`](https://github.com/nephilus/chief-ops) | Merged PR number and SHA recorded in `$HOME/.local/state/chief-ops/state.json`; override actor and reason when used; `chief-ops state validate` PASS |
| 7. Teardown and board update | [`hc-tidy`](https://github.com/nephilus/hc-tidy), [`omp-project-status`](https://github.com/nephilus/omp-project-status), [`opencode-project-status`](https://github.com/nephilus/opencode-project-status), [`chief-ops`](https://github.com/nephilus/chief-ops) | Closed panes from `hc kill/rm` with `hc-tidy` timer examples as the idle-pane backstop; stopped worker-only watchers; updated `board.json`; new `board-history.db` row pruned to the newest 100 events; `project-update` and deterministic `handoff render` packet |
