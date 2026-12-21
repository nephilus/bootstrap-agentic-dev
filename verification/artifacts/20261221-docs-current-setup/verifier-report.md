# Independent verifier report: branch `docs/current-setup`

- Verifier: fresh verifier agent (did not write the change), read-only except this report commit.
- Base: `origin/main` `8184ef9b6c8548b09adf74090fe5c50f678f959d`
- Verified head: `13d85c63b170f7d7239cf081ce01d452e8e0fa67`
- Builder commits: `9881e34`, `9207401`, `a23b6d3`, `555f516`, `13d85c6`

## Verdict

VERDICT: PASS

## Checklist

### 1. Diff scope and commit evidence

- `git diff --stat origin/main..HEAD` and `git diff --name-status origin/main..HEAD` touch only
  `README.md`, `docs/{architecture,auditing,authority-model,permissions,workflow}.md`,
  `provenance.json`, `templates/agents/AGENTS.md`, and `verification/artifacts/` evidence. No host
  files, no other repos, no audit or gate weakening. PASS.
- `git log origin/main..HEAD` lists five commits; every commit message carries one or more
  resolvable `Evidence:` lines (`artifact:`, `visual:`, or `command:`). PASS.

### 2. Project-generic check

- Grepped `docs/*.md`, `README.md`, `templates/`, and `provenance.json` for named projects,
  per-project statuses, and project context. Only generic placeholders remain:
  `<project>`, `<repo>`, `<run-id>`, `<you>`, `<app>`.
- Board examples are project-generic: `<project>: concise current state` and
  `Status: <concise current state in one or two sentences>`.
- `docs/workflow.md` states the board is project-generic and real rows live only in the local board.
- Tooling repo names appear only as layer/tooling names with GitHub links, never as projects worked on.
  PASS.

### 3. Chief support tooling section

- `docs/architecture.md` has a `## Chief support tooling` section listing all seven repos with
  GitHub URLs and one-line roles: `agent-sandbox`, `chief-ops`, `pstack-setup`,
  `omp-project-status`, `opencode-project-status`, `hc-tidy`, `bootstrap-agentic-dev`.
- Roles are consistent with `provenance.json` and the `## Layer repos` table.
- Links are syntactically valid (`https://github.com/nephilus/<repo>`).
- Cross-links resolve: `README.md` and `docs/workflow.md` point at
  `docs/architecture.md#chief-support-tooling`; `docs/architecture.md` links `#chief-support-tooling`;
  the matching heading exists. PASS.

### 4. Facts against the brief ground truth

- Chief runtime: Pi 1.10.0 at `$HOME/.moshi/chief` with profile model `deepseek-flash` and thinking
  high; omp dormant fallback at `$HOME/.omp/profiles/chief`; Pi replaced omp because of omp's
  stop-time `todo.reminders` auto-continue; retry guidance sets `todo.reminders: false`. PASS.
- State model: standing `board.json` plus adjacent SQLite `board-history.db` built on Node
  `node:sqlite`, 100-event prune in the same transaction; slim
  `$HOME/.local/state/chief-ops/state.json`; no `state.board`, no `events.jsonl`. PASS.
- Watchers: `chief-ops watch start|stop`, label-idempotent, `credgate ask-queue` every 30s and
  `nono policy requests` every 1m, default `--for 2h` expiry, armed only while workers are active,
  no manual 24h window. PASS.
- Guidance split: thin `$HOME/.agents/AGENTS.md` table of contents (about 4.9 KB from about 14.2 KB)
  with detail in `$HOME/.agents/docs/` (`howwework.md`, `routing.md`, `harness-pi-omp.md`,
  `harness-opencode.md`); `$HOME/.moshi/chief/MEMORY.md` is why/how only (about 7.7 KB) with no
  board snapshots, PR/SHA/CI status, or dated session logs. PASS.
- Provenance SHAs: `agent-sandbox` `ffb094a`, `chief-ops` `56a7148`, `pstack-setup` `946fbe7`,
  `omp-project-status` `a823af6`, `opencode-project-status` `5dc0acc`, `hc-tidy` `62bccce`. PASS.
- No doc contradicts the brief. PASS.

### 5. Gates run

| Command | Exit | Result |
| --- | --- | --- |
| `bash scripts/audit.sh` | 0 | 22 checks passed, `PASS: audit clean`, 105 text files scanned |
| `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` | 0 | 48 checks passed, `PASS: templates and docs check clean` |
| `VERIFY_RUN_ID=20261221-verifier-docs-current-setup bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch` | 0 | scratch copy and evidence dir created |
| `VERIFY_RUN_ID=20261221-verifier-docs-current-setup bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor` | 0 | all `PASS` lines |
| `VERIFY_RUN_ID=20261221-verifier-docs-current-setup bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive all` | 0 | clean audit, five negative audit fixtures, templates check, PR evidence accept/reject, strict commit accept/reject |
| `VERIFY_RUN_ID=20261221-verifier-docs-current-setup bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup` | 0 | scratch instance removed, evidence survived |
| `VERIFY_RUN_ID=20261221-verifier-docs-current-setup bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh proof` | 0 | fresh report written with 16 `PASS` assertions in `assertions.log` |
| `$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh . --ship` | 0 | all `PASS:` lines, `READY: . (ship mode)` |
| `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` | 0 | `evidence OK` |

The fresh verifier run directory `verification/artifacts/20261221-verifier-docs-current-setup/` was
removed after recording results so this commit contains only the verifier report. No live host
state was read or written.

### 6. Committed evidence report

- `verification/artifacts/20261221-docs-current-setup/report.md` includes commands and actual exits
  for the harness run, assertions, key output, visual proof embed, artifact paths, NOT VERIFIED
  section, and a fix-round section covering the project-generic scan, Chief support tooling section,
  fresh fix-round harness run, refreshed visual proof, ship readiness gate, and strict commit evidence
  gate. PASS.
- `visual-proof/audit.png` exists in both the main run and fix1 run; both are valid 936x647 PNGs;
  `visual-proof/index.md` exists in both and names the capture command, input log, timestamp, and
  limits. The main-run PNG was inspected and matches the real `bash scripts/audit.sh` output in
  `audit-pass-final.log` (22 PASS checks and `exit=0`), so it is a real terminal capture, not a mock.
  PASS.
- `verification/artifacts/20261221-docs-current-setup-fix1/` run directory exists with logs,
  `report.md`, `steps.tsv`, `assertions.log`, and visual proof. PASS.

## Skipped and out of scope

- Network fetch of the seven GitHub repo URLs was not performed; only link syntax and consistency
  with `provenance.json` were checked.
- Live host state and layer repo working trees were not read, per the brief.
- The `file` utility returned `Landlock initialisation failed (Operation not permitted)` in this
  sandbox; PNG signatures and dimensions were checked with `python3` instead and the image was read
  directly. No nono profile or host state was changed.

## Blast radius

Report-only change on the feature branch; no push performed by the verifier.
