# Visual proof for 20261222-ask-auto-agy-sudo

- File: audit.png
- Shows: the real `bash scripts/audit.sh` run on this branch from `audit-pass.log`, ending with `PASS: audit clean (22 checks passed)` and `exit=0`.
- Capture command: `~/.agents/pstack/enforce/capture-proof terminal --input verification/artifacts/20261222-ask-auto-agy-sudo/audit-pass.log --out verification/artifacts/20261222-ask-auto-agy-sudo/visual-proof/audit.png --title "scripts/audit.sh PASS summary (exit 0)"`
- Captured at: 2026-12-21T22:33:15Z
- Limits: terminal render of the audit log only; it does not show the negative fixture logs, the template check, or the evidence-gate checks, which are recorded in `report.md` and the per-step logs.
