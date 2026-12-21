# Independent verifier report: ask-auto / agy / sudo docs update

- Repo: `bootstrap-agentic-dev`
- Branch: `docs/ask-auto-agy-sudo-updates` at `ed6bbda` against `origin/main` `70c2bd7`
- Verifier role: independent, read-only except this report-only commit
- Verdict: **PASS**

## Goal

Confirm the docs-only branch accurately reflects the 2026-12-22 changes (`ask-answer.sh auto` triage and watcher command, agy worker auth grants and file token shim, visible `hc` sudo pane instead of `foot`), passes the repo verification skill and evidence gates, and contains no secrets.

## Checklist

### 1. Diff scope: PASS

Command:

```sh
git diff --name-status origin/main..HEAD
```

Output:

```text
M	README.md
M	docs/architecture.md
M	docs/auditing.md
M	docs/authority-model.md
M	docs/loop.md
M	docs/permissions.md
M	docs/workflow.md
A	verification/artifacts/20261222-ask-auto-agy-sudo/assertions.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/audit-fail-invariant.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/audit-fail-json.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/audit-fail-ordering.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/audit-fail-provenance.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/audit-fail-secret.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/audit-pass.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/before-after.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/cleanup.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/doctor.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-accept.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-add-bad.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-add.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-bad.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-base.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-good.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-commit-reject.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-git-add.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-git-init.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-pr-accept.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/evidence-pr-reject-quiet.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/launch.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/report.md
A	verification/artifacts/20261222-ask-auto-agy-sudo/steps.tsv
A	verification/artifacts/20261222-ask-auto-agy-sudo/templates.log
A	verification/artifacts/20261222-ask-auto-agy-sudo/visual-proof/audit.png
A	verification/artifacts/20261222-ask-auto-agy-sudo/visual-proof/index.md
```

Only `README.md`, `docs/*.md`, and the evidence directory changed. No scripts, templates, provenance, or host config. `templates/agents/*` was not touched (not needed).

### 2. Content accuracy vs source repos: PASS

Sources read (read-only, sibling work repos under `~/Work`):

| Claim in docs | Source | Check |
| --- | --- | --- |
| `ask-answer.sh auto [--dry-run]` subcommand | `agent-sandbox/scripts/ask-answer.sh:21` usage line, `cmd_auto` at line 553, dispatch at line 658 | Match |
| Grants read-only non-secret reads allowlisted from `host/agent-profile.json` `filesystem.read` / `read_file` | `ask-answer.sh` `load_profile()` reads `read` and `read_file`; `classify_request` grants `read-allowlist` only for allowlisted roots | Match |
| Denies secret/deny paths, non-read ops, writes outside `$WORKDIR`/`/tmp`, unknown capabilities | `ask-answer.sh` outputs `DENY secret-path`, `DENY non-read-op`, `DENY write-outside-workspace`, `DENY unknown-capability` | Match |
| Cards ambiguous reads and broad parent paths | `CARD broad-parent`, `CARD read-not-allowlisted`, `CARD write-workspace` (in-workspace writes are also carded, which the docs do not claim are granted) | Match, no contradiction |
| Profile grants `$HOME/.config/antigravity` (allow) | `host/agent-profile.json:40` | Match |
| Profile grants read-only `$HOME/.gemini`; contents are already-granted subpaths plus 0-byte `antigravity-unified-session` marker | `host/agent-profile.json:71-74`, tests `test-agy-profile.mjs:69-86` | Match |
| `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` exported by agy shim unless set | `host/agy:29` `export AGY_CLI_FORCE_FILE_TOKEN_STORAGE="${AGY_CLI_FORCE_FILE_TOKEN_STORAGE:-1}"` | Match |
| agy file token store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified`, keyring unavailable in sandbox | `agent-sandbox/.agents/skills/verify-cred-proxy/features/agy-worker.md:8,18`, `host/agy:24-28` | Match |
| 30s `credgate ask-queue` watcher runs `ask-answer.sh auto` | `chief-ops/src/watch.js` `WATCHERS[0]`: label `credgate ask-queue`, every `30s`, command `$HOME/Work/agent-sandbox/scripts/ask-answer.sh auto`; `DEFAULT_WATCH_FOR = "2h"` | Match |
| Visible `hc` pane command and no detached `foot` window | `agent-sandbox/docs/AGENT-AUTHORITY.md:80`, `agent-sandbox/docs/NONO-SANDBOX.md:126` | Match, command string identical |

Stale-claim checks (grep over `README.md` and `docs/`):

- `grep -rn "foot window\|foot\b" README.md docs/` -> only `docs/authority-model.md:78`, the warning against detached `foot` windows.
- `grep -rn "\.gemini" README.md docs/` -> every hit states the read-only grant; no "not granted" text.
- `grep -rn "watcher.*pending\|ask-answer.sh pending" README.md docs/` -> `pending` appears only as the manual Chief command, never as the watcher command.

### 3. Verification commands: PASS

| Command | Exit | Output summary |
| --- | --- | --- |
| `bash scripts/audit.sh` | 0 | `PASS: audit clean (22 checks passed)` |
| `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` | 0 | `PASS: templates and docs check clean (52 checks passed)` |
| `VERIFY_RUN_ID=20261222-verifier-ask-auto-agy-sudo bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch` | 0 | scratch instance created, evidence dir created |
| `... verify.sh doctor` | 0 | 20 `PASS` lines, including template check pass |
| `... verify.sh drive all` | 0 | 14 `PASS` assertions: clean audit, five negative audit fixtures, templates, PR gate accept/reject, strict commit accept/reject |
| `... verify.sh cleanup` | 0 | scratch instance removed; verifier run dir removed after capturing logs |

The verifier ran its own fresh `VERIFY_RUN_ID` (`20261222-verifier-ask-auto-agy-sudo`) and did not run cleanup on the builder's `20261222-ask-auto-agy-sudo` run.

### 4. Evidence: PASS

| Command | Exit | Output |
| --- | --- | --- |
| `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` | 0 | `evidence OK` |
| `node enforce/evidence-check.mjs pr --repo . --body pr-body-ask-auto-agy-sudo.md` | 0 | `evidence OK` |

Artifacts present under `verification/artifacts/20261222-ask-auto-agy-sudo/`:

- `report.md` with commands, exit codes, assertions, and a `## NOT VERIFIED` section (present at line 582, listing layer repo internals, live host state, no privileged/VM checks, missing `check-templates.sh`, and the untracked PR body).
- `visual-proof/audit.png` (non-empty PNG, UI/terminal proof) and `visual-proof/index.md` naming file, capture command, timestamp, and limits.
- `steps.tsv` and `assertions.log` consistent with the logs.

### 5. No secrets: PASS

- `git diff origin/main..HEAD | grep -nE "ya29\.|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|apiKey\s*=\s*['\"][A-Za-z0-9]{8,}"` -> no matches (exit 1).
- Same pattern grep over `verification/artifacts/20261222-ask-auto-agy-sudo/` -> no matches (exit 1).
- `scripts/audit.sh` secret-free check also passes on the repo including the artifacts.

## Notes (non-blocking)

- Docs describe auto triage as denying writes outside `$WORKDIR` and `/tmp` and carding ambiguous reads and broad parents; `ask-answer.sh` also cards writes that stay inside `$WORKDIR`/`/tmp` (`write-workspace`). The docs never claim such writes are granted, so this is an omission of detail, not a contradiction.
- `pr-body-ask-auto-agy-sudo.md` is intentionally untracked (`?? pr-body-ask-auto-agy-sudo.md` in `git status`) and is not part of the branch diff.

## Evidence

- artifact: `verification/artifacts/20261222-ask-auto-agy-sudo/report.md` -- builder proof run with commands, exit codes, NOT VERIFIED items
- artifact: `verification/artifacts/20261222-ask-auto-agy-sudo/verifier-report.md` -- this report
- command: `bash scripts/audit.sh` -- PASS: audit clean (22 checks passed)
- command: `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` -- PASS: templates and docs check clean (52 checks passed)
- command: `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` -- evidence OK
- visual: `verification/artifacts/20261222-ask-auto-agy-sudo/visual-proof/audit.png` -- builder terminal proof of audit pass
