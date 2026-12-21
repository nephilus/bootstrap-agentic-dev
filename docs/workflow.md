# Work-unit workflow

A work unit is one small branch-and-PR change with a finish condition, a required evidence artifact, and an independent verifier. The Chief coordinates; a fresh sandboxed worker implements; a separate fresh verifier checks the result. The self-built tooling behind these steps is grouped in [Chief support tooling](architecture.md#chief-support-tooling), with links to each repo.

## Chief runtime and state reload

The Chief runs on Pi 1.10.0 in the role folder `$HOME/.moshi/chief` with profile model `deepseek-flash` and thinking high. omp is a dormant fallback at `$HOME/.omp/profiles/chief`. Handoff and memory are not auto-loaded: after appointment, restart, compaction, or `/clear`, run `moshi-hook chief memory` and `moshi-hook chief tasks`, and read the standing board at `$HOME/.local/state/omp-project-status/board.json`.

Pi live-work tools are `TaskCreate`, `TaskUpdate`, and `TaskList`; the standing board lives in the rpiv-todo `todo`. Moshi work uses `moshi-hook chief tasks|agents|timers|read`, and `/chief-handoff` writes the compaction handoff.

`$HOME/.agents/AGENTS.md` is a thin table of contents. Standing rules and the pstack block stay there; detail moved to `$HOME/.agents/docs/`: `howwework.md` (operating contract), `routing.md` (skill routing), `harness-pi-omp.md`, and `harness-opencode.md`. `$HOME/.moshi/chief/MEMORY.md` is the non-transactional note: why the machine and work run as they do, durable project context, and deferred items, pointing at the board and `AGENTS.md`. It holds no board snapshots, PR/SHA/CI status, or dated session logs. `howwework.md` includes the worker-only watchers described in sections 3 and 9.

## 1. Repo-readiness gate

Before briefing implementation, verification, or shipping work, run:

```sh
$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh <repo>
$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh <repo> --ship   # before push or merge
```

Record the PASS output in the live task. The repo must have:

- `.pstack/evidence.yml` with `strict: true`;
- executable `enforce/evidence-check.mjs`;
- `.github/workflows/evidence.yml` invoking `evidence-check.mjs`;
- `.github/pull_request_template.md` with the mandatory pstack sections (`Finish condition`, `Verification` or `Evidence`, `Independent verifier`, `Deferrals`);
- `.agents/skills/verify-<app>/SKILL.md` with `Launch`, `Doctor`, `Drive`, `Evidence`, `Cleanup`, and `Helpers` sections, a `features/` map with `README.md` and at least one feature file, and a helper under `scripts/`.

If the gate fails, bootstrapping the scaffolding is part of the work unit. Never skip PR or evidence gates and never accept "the project has none" without a written owner-approved exemption at `.pstack/verify-exemption.md`. [`pstack-setup`](https://github.com/nephilus/pstack-setup) ships this gate and the verification-skill scaffolding.

## 2. Fresh-worker brief

Every launch brief restates the finish condition, evidence path, verification skill, affected feature files, scope, safety bounds, and reply format. Its first two lines are literal:

```text
Read $HOME/.agents/pstack/current/skills/poteto-mode/worker.md before anything else.
Read $HOME/.agents/pstack/current/skills/poteto-mode/SKILL.md in full, including its Principles, before any work.
```

Expand `$HOME` to the absolute path in a real brief. Fresh workers do not inherit an interactive slash command, and the pstack skills are hidden from automatic model invocation, so reading the files from the brief is how the instructions reach the worker. Name any other routed skill the unit needs (for example `create-verification-skill`, `show-me-your-work`, the repo `verify-<app>` skill, and the shipping and PR playbooks).

A brief also states:

- work unit and owner approval status;
- finish condition and exact artifact path under `verification/artifacts/<run-id>/`;
- required evidence commands with before/after values and NOT VERIFIED markers;
- scope and safety: untouched paths, no sandbox profile changes, no direct main commits, no force-push;
- writable report path and reply format (outcome first, exact SHAs and command output, artifacts, skipped items, blockers).

## 3. Launch via moshi-hook chief

1. Create or claim the live task and set it `in_progress` with the finish condition before launching anything.
2. Resolve the worker from the registry:
   `python3 $HOME/.agents/skills/chief-dispatch/scripts/workers.py resolve --role builder --project <repo>`
   Resolution order is explicit `--worker <name>` > `[projects]` > `[roles]` > `default`. Supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems). The worker harness comes from `$HOME/.agents/workers.toml`, whose default is `pi`; all three launch inside the shared nono profile through their shims, and agy uses the same nono profile and shim pattern and is selected explicitly. The shared profile grants `$HOME/.config/antigravity` and a read-only `$HOME/.gemini` for agy's startup extension scan; agy uses the file token store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` because the sandbox has no keyring, and its shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set. The sandbox, ask queue, and worker registry come from [`agent-sandbox`](https://github.com/nephilus/agent-sandbox); the watcher helper comes from [`chief-ops`](https://github.com/nephilus/chief-ops).
3. Launch:
   `moshi-hook chief launch <agent> <dir> "<brief>"`
   Use the worker's `agent` field as the first argument.
4. On the first worker dispatch, arm the two worker-only Moshi watchers:
   `chief-ops watch start`
   It is label-idempotent, arms `credgate ask-queue` every 30s (label `credgate ask-queue`, running `ask-answer.sh auto`) and `nono policy requests` every 1m (label `nono policy requests`), and defaults to a `--for 2h` expiry fallback so a missed stop lapses. No worker means no watcher; do not arm these two by hand with a 24h window.
5. Record the selected worker, agent handle, and pane in the live task, then end the turn. Do not run polling loops, sleeps, or waits. The multiplexer's completion notification wakes the Chief when the worker finishes.

## 4. Independent fresh verifier

Every mutating or PR work unit gets a separate fresh agent that did not write the change:

1. Resolve with `workers.py resolve --role verifier --project <repo>` and launch with the same first two brief lines plus a PASS/FAIL checklist and the repo verification skill.
2. The verifier runs `.agents/skills/verify-<app>` end to end, checks the feature map and affected feature files, checks commit `Evidence:` lines and committed artifacts, and checks the diff against the brief.
3. It is read-only except for one report-only commit after PASS: write `verification/artifacts/<run-id>/verifier-report.md` and commit only that file on the feature branch with resolvable `Evidence:` lines. It does not push.
4. Record `verdict: PASS|FAIL` in the PR `## Independent verifier` section with the report path. Only a PASS from that fresh agent counts; green CI and bot approvals are not verdicts.
5. The verified SHA must equal the merged SHA. If the branch changes after the verdict, re-check whether the patch is equivalent or re-verify.

## 5. PR body gates

Open the PR ready for review, never as a draft. Title: `type(scope): subject`. Body: one-minute briefing under 40 lines with these `##` headings in order, dropping empty ones: `Why`, `What changed`, `Scope`, `Tradeoffs`, `Blast Radius`, `Verification`. The pstack template adds the mandatory gates:

- `## Finish condition`
- `## Verification` with at least one resolvable `artifact:` file or URL, `command:` that exists, or local `visual:` item; CI alone is rejected
- `## Visual proof` with at least one resolved local visual media file under `verification/artifacts/<run-id>/visual-proof/` and an `index.md` naming what each file shows, the capture command and timestamp, and limits. The pstack evidence gate requires a resolved `visual:` artifact there plus `index.md`. Render terminal proof with `$HOME/.agents/pstack/enforce/capture-proof terminal`.
- `## Independent verifier` with `agent/session:` and `verdict: pass`
- `## Deferrals` (`none — <reason>` if nothing is deferred)
- `## Layer` (1 loaded every turn, 2 mechanical gate, 3 prose skill)

Run both gates locally before pushing:

```sh
node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict
node enforce/evidence-check.mjs pr --repo . --body /tmp/pr-body.md
```

Every branch commit carries resolvable `Evidence:` lines (`artifact:` under the commit tree, `command:` resolving outside CI, or `visual:` media). Evidence reports are committed under `verification/artifacts/`, never left untracked. [`pstack-setup`](https://github.com/nephilus/pstack-setup) provides `evidence-check.mjs`, the pre-push gate, and the PR template.

## 6. CI green

`.github/workflows/evidence.yml` runs `enforce/evidence-check.mjs` for PR bodies and pushed commits. Wait for the workflow result by the harness notification or a timed check, then re-query the actual CI state before reporting it. A merge command that only queues a PR is not a merge.

## 7. Merge

The Chief merges only the contiguous verified run rooted at the bottom, once the fresh verifier has PASSed and PR CI is green. The verified SHA must equal the merged SHA. Read the PR back after merging to confirm the state and base branch. The implementing worker does not merge.

## 8. Record-land

After merge, record the landing through the workflow ledger:

```sh
chief-ops record-land --repo <path> --pr <number> --user-visible <yes|no>
```

It reads the merged PR and successful main CI through the forge, refuses mismatched or pending PRs, writes the slim ledger (`$HOME/.local/state/chief-ops/state.json`) atomically with private modes, and records the merged PR number and SHA in place. There is no `events.jsonl` and no board inside the ledger. Overrides require both an override actor and an override reason. It does not reset maintenance outcomes. [`chief-ops`](https://github.com/nephilus/chief-ops) owns `record-land` and the ledger.

## 9. Teardown panes

Once the unit is landed (PR merged and recorded, or a report-only unit accepted) and its live task is closed, the Chief closes that unit's finished builder and verifier panes:

```sh
hc kill <pane>
hc rm <pane>
```

Confirm the pane is idle/finished and is not the Chief or an active builder/verifier first. Do not leave finished panes idle for the tidy timer; the tidy timer is the backstop, not the teardown step. Fresh agents are the default. Reuse a builder within the same active unit only for a fix round when costly state lives in that pane, and never reuse a verifier for the change it verified. [`hc-tidy`](https://github.com/nephilus/hc-tidy) provides the tidy CLI and timer examples.

After the last worker is torn down, cancel the worker-only watchers with `chief-ops watch stop`. No worker means no watcher; do not leave the ask-queue and nono policy watchers armed by hand with a 24h window.

## 10. Board row update

Update the standing board row in the same turn as every handoff, launch, agent report, verifier verdict, merge, or timer change. Rewrite both subject and description in place; do not append logs. Every board mutation appends one row to `$HOME/.local/state/omp-project-status/board-history.db` (SQLite, built on Node's `node:sqlite`) adjacent to `board.json`, and the same transaction prunes history to the newest 100 events. The board itself is the single standing `board.json`, not `state.board`; there is no `events.jsonl`.

Subject format (roughly 80 characters max, no `#<id>` prefix):

```text
<project>: <concise current state>
```

Description format:

```text
Status: <concise current state in one or two sentences>
Blockers: <none | one sentence naming the blocker and what unblocks it>
Next: <one sentence with the recommended next step or owner decision>
```

The board is project-generic: keep this blueprint and its templates free of real project names, repos, and statuses; real rows live only in the local board. [`omp-project-status`](https://github.com/nephilus/omp-project-status) and [`opencode-project-status`](https://github.com/nephilus/opencode-project-status) provide the standing board views and rolling history.

Write `Blockers: none` explicitly when clear. Never set a standing row to `in_progress` or `completed`; live work belongs in live task records. Delete any non-board, duplicate, stale, or completed rows. One pending row per standing project plus one operations (reminders) row is the whole standing board.

The daily 09:00 Chief review (`$HOME/.moshi/chief/DAILY-REVIEW.md`) writes `$HOME/.moshi/chief/reviews/<YYYY-MM-DD>.md`, cleans the standing board to exactly one pending row per standing project plus one reminders row, and rationalizes `$HOME/.moshi/chief/MEMORY.md` to the why/how note only.
