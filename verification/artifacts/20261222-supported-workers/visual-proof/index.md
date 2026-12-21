# Visual proof for 20261222-supported-workers

- File: audit.png
- Shows: the real `bash scripts/audit.sh` run on this branch from `audit-pass.log`, ending with `PASS: audit clean (22 checks passed)` and `exit=0`.
- Capture command: `~/.agents/pstack/enforce/capture-proof terminal --input verification/artifacts/20261222-supported-workers/audit-pass.log --out verification/artifacts/20261222-supported-workers/visual-proof/audit.png --title "scripts/audit.sh PASS summary (exit 0)"`
- Captured at: 2026-12-21T16:49:35Z
- Limits: terminal render of the audit log only; it does not show the negative fixture logs or the template and evidence gate checks, which are recorded in `report.md` and the per-step logs.
