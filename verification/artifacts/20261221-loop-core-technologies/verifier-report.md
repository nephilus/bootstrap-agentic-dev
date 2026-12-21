# Independent verifier report: docs/loop-core-technologies

- Verdict: PASS
- Branch: `docs/loop-core-technologies`
- Verified change: `origin/main..86dc6835ef9eefe751c10fe9117165a76c8cacca`, base `origin/main` `5cf4ad4`
- Builder commits: `ecc570a` (docs(loop): lead with the agentic development loop and core technologies), `86dc683` (docs(verify): record loop-core-technologies proof run)
- Verifier role: fresh agent that did not write the change; read-only except for this report commit
- Date: 2026-12-21

## Goal

Confirm the repo leads with the agentic development loop across tooling, explains the core
technologies behind it, keeps docs project-generic and sanitized, and keeps every repo gate green.

## Checks and results

| # | Check | Command | Result |
| --- | --- | --- | --- |
| 1 | Diff scope | `git diff --name-status origin/main..HEAD`; `git show --stat ecc570a 86dc683` | PASS: docs (`README.md`, `docs/loop.md`, `docs/architecture.md`), provenance metadata, verification feature doc and template checker, and `verification/artifacts/20261221-loop-core-technologies/` evidence only. No live host state, templates, or policy files touched. |
| 2 | Evidence lines on commits | `git log --format='%H%n%B' origin/main..HEAD` | PASS: both commits carry resolvable `Evidence:` lines (`artifact: docs/loop.md`, `artifact: verification/artifacts/20261221-loop-core-technologies/report.md`). |
| 3 | Template checker change justified | `git diff origin/main..HEAD -- .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py` | PASS: adds `docs/loop.md` to the required files list (one line); all previous 48 checks intact, total checks 49. No check removed or weakened. Feature doc `features/templates.md` updated to match. |
| 4 | Provenance change justified | `git diff origin/main..HEAD -- provenance.json` | PASS: adds `docs/loop.md` reference list for the six layer repos it links; existing layers and references unchanged; audit reference check passes. |
| 5 | Loop diagram and lifecycle coverage | read `docs/loop.md`; `grep -n '^```' docs/loop.md README.md` | PASS: `docs/loop.md` opens with a plain-markdown ASCII loop diagram covering owner brief/triage + readiness gate, fresh worker launch, nono implement, evidence + independent verifier, PR/CI gates, merge + record-land, teardown + board update, and next unit/daily review. Fences balanced (8 pairs in `docs/loop.md`, 2 pairs in `README.md`), no broken fences. |
| 6 | Per-step detail | read `docs/loop.md` sections 1 to 7 | PASS: each step names Action, Command or contract, Tooling owner, and State read and written. README starts with a condensed loop diagram and links to `docs/loop.md`. |
| 7 | Core technologies accuracy | read `docs/loop.md` Core technologies against `docs/architecture.md`, `docs/workflow.md`, `docs/authority-model.md`, `docs/permissions.md`, `docs/auditing.md`, `templates/nono/README.md` | PASS: covers nono deny-by-default profile and seccomp-notify interception, credgate proxy + ask queue + `sudo-request`, Pi/omp harness, Moshi/moshi-hook/hc daemons, pstack evidence machinery, chief-ops slim ledger and `record-land`, standing board + `board-history.db` (`node:sqlite`, 100-event prune), GitHub forge + Actions, plain-file state/config formats, and `scripts/audit.sh`. No contradiction found with the existing docs. |
| 8 | Tooling map | grep repo links and inspect table in `docs/loop.md`; read `docs/architecture.md` Layer repos and Chief support tooling | PASS: per-step table links all seven repos to `https://github.com/nephilus/<repo>` URLs (`agent-sandbox`, `chief-ops`, `pstack-setup`, `omp-project-status`, `opencode-project-status`, `hc-tidy`, `bootstrap-agentic-dev`) and names artifacts/state produced. `docs/architecture.md` keeps one ownership table in Chief support tooling and Layer repos points to it and the loop map, with no duplicated table. |
| 9 | Project-generic and sanitized | grep `docs/*.md`, `README.md`, `templates/`, `provenance.json` for personal paths, private IPs, secrets, named projects, statuses; audit scan | PASS: only documented placeholders (`<project>`, `<repo>`, `<run-id>`, `<app>`, `$HOME`, `%h`) and tooling repo names appear. No personal home paths, private IPs, secrets, or per-project statuses. |
| 10 | Em dashes in new prose | `grep -Pn '\x{2014}' README.md docs/loop.md docs/architecture.md` | PASS: no em dashes in new or modified docs. The only em dash in docs is pre-existing `docs/workflow.md:83`. |
| 11 | Repo audit | `bash scripts/audit.sh` | PASS: exit 0, 22 checks passed, `PASS: audit clean (22 checks passed)` (132 text files scanned). |
| 12 | Template and doc structure | `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` | PASS: exit 0, `PASS: templates and docs check clean (49 checks passed)`. |
| 13 | Verify harness fresh run | `VERIFY_RUN_ID=20261221-loop-core-technologies-verifier bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch`, then `doctor`, `drive all`, `cleanup`, `proof` | PASS: all exit 0; 16 assertions PASS including five audit negative cases, template check, PR evidence accept/reject, strict commit evidence accept/reject, cleanup preserving evidence. Scratch instance removed. |
| 14 | Repo readiness ship gate | `$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh . --ship` | PASS: exit 0, `READY: . (ship mode)`, including strict commit evidence resolves for `origin/main..HEAD`. |
| 15 | Strict commit evidence | `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` | PASS: exit 0, `evidence OK` before and after this report commit. |
| 16 | Builder proof run artifacts | list and read `verification/artifacts/20261221-loop-core-technologies/{report.md,steps.tsv,assertions.log,*.log,visual-proof/index.md}` | PASS: report, steps, 16 PASS assertions, per-step logs, and visual proof exist; logs record exact commands and expected/actual exits including negative cases. |
| 17 | Visual proof is real capture | python PNG header check on `visual-proof/audit.png`; read `visual-proof/index.md` | PASS: valid PNG magic, 936x647, 84110 bytes; index names input log `audit-pass.log`, capture command, timestamp, and limits. Matches builder report. |
| 18 | Worktree hygiene | `git status --short` before report commit | PASS: clean; fresh verifier scratch instance removed and temporary verifier run directory removed after inspecting assertions. |
| 19 | Report commit scope | `git show --name-status --oneline HEAD` after commit | PASS: commit contains only `verification/artifacts/20261221-loop-core-technologies/verifier-report.md` with a resolvable `Evidence:` line. |

## Commands and exits

```text
bash scripts/audit.sh -> exit 0
python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py . -> exit 0
VERIFY_RUN_ID=20261221-loop-core-technologies-verifier verify.sh launch -> exit 0
VERIFY_RUN_ID=20261221-loop-core-technologies-verifier verify.sh doctor -> exit 0
VERIFY_RUN_ID=20261221-loop-core-technologies-verifier verify.sh drive all -> exit 0
VERIFY_RUN_ID=20261221-loop-core-technologies-verifier verify.sh cleanup -> exit 0
VERIFY_RUN_ID=20261221-loop-core-technologies-verifier verify.sh proof -> exit 0
$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh . --ship -> exit 0
node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict -> exit 0 (before report commit and after report commit)
```

## Evidence paths

- `verification/artifacts/20261221-loop-core-technologies/report.md`
- `verification/artifacts/20261221-loop-core-technologies/steps.tsv`
- `verification/artifacts/20261221-loop-core-technologies/assertions.log`
- `verification/artifacts/20261221-loop-core-technologies/audit-pass.log`
- `verification/artifacts/20261221-loop-core-technologies/audit-fail-{invariant,ordering,json,provenance,secret}.log`
- `verification/artifacts/20261221-loop-core-technologies/visual-proof/audit.png`
- `verification/artifacts/20261221-loop-core-technologies/visual-proof/index.md`
- `verification/artifacts/20261221-loop-core-technologies/verifier-report.md` (this report)

## Limits and NOT VERIFIED

- Layer repo internals, remote commit SHAs in `provenance.json`, and live host systemd/config state were not inspected or fetched; no live host state writes were made.
- The fresh verifier harness evidence directory was inspected for assertions, steps, and logs, then removed to keep the worktree limited to this report commit.
- Visual proof PNG was checked by magic bytes and dimensions, not inspected pixel by pixel.
- One sandbox diagnostic was observed while inspecting the PNG with the host `file` binary: `file: Landlock initialisation failed (Operation not permitted)` (exit 1). The PNG was inspected with Python instead and the verification was unaffected.
- The report commit was not pushed.
