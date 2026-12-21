# Independent verifier report: docs/supported-workers

- Verdict: **PASS**
- Branch: `docs/supported-workers` at `0063322` (`docs(verify): record supported-workers proof run`)
- Base: `origin/main` at `991da07`
- Verified at: 2026-12-21T16:50:14Z
- Scope: independent read-only verification of builder commits `26718a5` (docs) and `0063322` (verification proof run), plus this report commit.

## Goal

Confirm the supported worker harness documentation and registry template changes are consistent, scoped to docs/templates/proof artifacts, pass the repo gates fresh, and do not push or open a PR.

## Checklist

### 1. Diff scope

Command: `git diff --name-status origin/main..HEAD`

Result: PASS. Only these paths changed:

- `README.md`
- `docs/architecture.md`
- `docs/authority-model.md`
- `docs/loop.md`
- `docs/workflow.md`
- `templates/agents/AGENTS.md`
- `templates/agents/workers.toml`
- `verification/artifacts/20261222-supported-workers/*`

No code, host files, or secrets were touched. `bash scripts/audit.sh` reports `PASS: repo is secret-free (184 text files scanned)` and `PASS: repo is sanitized: no personal home paths or private IPs (184 text files scanned)`.

### 2. Doc and template content

Result: PASS.

- Harness set is stated consistently as pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems) across README, `docs/architecture.md`, `docs/authority-model.md`, `docs/loop.md`, `docs/workflow.md`, and `templates/agents/AGENTS.md`.
- README loop diagram and `docs/loop.md` loop diagram both use `pi/omp/agy`.
- agy is described as using the same nono profile and shim pattern as pi and being selected explicitly.
- No claim that the host rollout is applied. The builder report states the docs describe the pattern only.
- `templates/agents/workers.toml` keeps the sanitized `worker-a`/`worker-b` convention and adds a sanitized `[workers.worker-c]` entry for the sandboxed agy harness; worker-a is named for pi and worker-b for omp.
- No leftover harness-set wording that contradicts the new set. Remaining `omp` dormant fallback mentions refer to the Chief runtime, not the worker harness set.

### 3. Fresh repo gates

All run fresh on `0063322` from the repo root:

- `bash scripts/audit.sh` -> exit 0, `PASS: audit clean (22 checks passed)`, no `FAIL` lines.
- `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` -> exit 0, `PASS: templates and docs check clean (52 checks passed)`, no `FAIL` lines.
- Verification harness with fresh `VERIFY_RUN_ID=20261222-supported-workers-verify`:
  - `verify.sh launch` -> exit 0.
  - `verify.sh doctor` -> exit 0, all `PASS`.
  - `verify.sh drive all` -> exit 0; 16 assertions recorded, all `PASS`, including clean audit, five audit rejection fixtures, template check, and PR body plus strict commit evidence acceptance/rejection fixtures.
  - `capture-proof terminal` rendered `audit.png` (936x647) into the fresh proof directory.
  - `verify.sh cleanup` -> exit 0; scratch removed, evidence survived.
  - `verify.sh proof` -> exit 0.
  - Fresh artifact directory `verification/artifacts/20261222-supported-workers-verify/` and scratch `/tmp/verify-bootstrap-agentic-dev-20261222-supported-workers-verify/` were removed after the run; working tree stayed clean.
- `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` -> exit 0, `evidence OK`.
- `~/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh --ship .` -> exit 0, `READY: . (ship mode)`.

### 4. Builder visual proof and report

Result: PASS.

- `verification/artifacts/20261222-supported-workers/report.md` is committed in `0063322`.
- `verification/artifacts/20261222-supported-workers/visual-proof/audit.png` is a valid PNG (84,332 bytes, 936x647, magic `89504e470d0a1a0a`).
- `verification/artifacts/20261222-supported-workers/visual-proof/index.md` names the content, capture command, timestamp `2026-12-21T16:49:35Z`, and the limit that it covers the audit log only.
- `git ls-remote origin` shows no `refs/heads/docs/supported-workers`; only `refs/heads/main` and existing PR refs `refs/pull/1..4/head`, so the branch has not been pushed and no PR was opened for it. `gh pr list` could not confirm independently because the host `gh` is unauthenticated (HTTP 401).

## Skipped or limited items

- Live host rollout and live host systemd/config state are out of scope for this blueprint repo and were not checked. No host files were read or edited.
- `gh pr list` returned HTTP 401 (not authenticated). No PR confirmation relies on `gh`; absence of the pushed branch ref in `git ls-remote origin` establishes the branch was not pushed, and a PR cannot exist for an unpushed branch.

## Blockers

None.

## Evidence

- `verification/artifacts/20261222-supported-workers/report.md`
- `verification/artifacts/20261222-supported-workers/visual-proof/audit.png`
- `verification/artifacts/20261222-supported-workers/visual-proof/index.md`
- `verification/artifacts/20261222-supported-workers/verifier-report.md`
