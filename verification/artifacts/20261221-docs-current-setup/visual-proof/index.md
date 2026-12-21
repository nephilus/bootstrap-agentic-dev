# Visual proof index

Run: `20261221-docs-current-setup`

## Files

- `audit.png` - rendered terminal capture of the real `bash scripts/audit.sh` output from the final fix-round state, showing 22 `PASS:` checks and the `PASS: audit clean (22 checks passed)` summary with `exit=0`.

## Capture details

- Input log: `verification/artifacts/20261221-docs-current-setup/audit-pass-final.log`
- Capture command:

  ```sh
  $HOME/.agents/pstack/enforce/capture-proof terminal \
    --input verification/artifacts/20261221-docs-current-setup/audit-pass-final.log \
    --out verification/artifacts/20261221-docs-current-setup/visual-proof/audit.png \
    --title "scripts/audit.sh PASS summary (exit 0)"
  ```

- Captured at: `2026-12-21T11:27:04Z`
- Renderer output: PNG 936x647, 84475 bytes (valid PNG, non-blank).

## Limits

- This is a static render of the captured terminal text, not a live terminal session or a mock UI.
- It proves the clean audit path on this repo at the final fix-round state. It does not fetch remote layer repos or prove a live host deployment; those are out of scope and listed under `NOT VERIFIED` in `report.md`.
- The image renders the real log only. No secrets, hostnames, or personal paths appear in the input.
