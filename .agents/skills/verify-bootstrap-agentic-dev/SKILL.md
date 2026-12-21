---
name: verify-bootstrap-agentic-dev
description: "Verify the bootstrap-agentic-dev blueprint repo end to end with isolated proof: launch a scratch copy, doctor the repo scaffolding, drive the audit script (clean and negative cases), templates/docs checks, and evidence gate fixtures, capture evidence and visual proof, clean up, and write the proof report. Use when verifying docs, templates, scripts/audit.sh, provenance.json, pstack scaffolding, or evidence gates in this repo."
disable-model-invocation: true
---

# Verify bootstrap-agentic-dev

`bootstrap-agentic-dev` is a blueprint repo: markdown docs, JSON/TOML/systemd templates, a
self-contained audit script, provenance metadata, and pstack evidence scaffolding. Its user-facing
surfaces are the audit CLI (`bash scripts/audit.sh`), the template files, the evidence gate
(`node enforce/evidence-check.mjs`), and this verification skill. There is no server to keep alive.
Every run uses a fresh `VERIFY_RUN_ID`, works against a scratch copy for mutating negative tests,
writes proof under `verification/artifacts/<VERIFY_RUN_ID>/`, and never touches live host config or
other repos.

## Launch

Run from the repository root. Choose a fresh run id.

```sh
export VERIFY_RUN_ID=20261221-bootstrap-agentic-dev
bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch
```

Launch creates `verification/artifacts/<RUN_ID>/`, recreates scratch
`/tmp/verify-bootstrap-agentic-dev-<RUN_ID>/`, copies the repo (without `.git` and
`verification/artifacts`) into the scratch `repo/`, writes `launch.log` with tool versions and
branch facts, and initializes `steps.tsv` and `assertions.log`.

Ready means `launch` exited 0 and `doctor` exits 0.

## Doctor

One read-only check that answers "is this instance worth driving?". It writes
`verification/artifacts/<RUN_ID>/doctor.log` and appends a row to `steps.tsv`.

```sh
export VERIFY_RUN_ID=20261221-bootstrap-agentic-dev
bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor
```

Doctor checks:

- The scratch copy exists and is separate from the real repo; the evidence dir exists.
- `python3`, `node` (>= 18), and `git` are available.
- `scripts/audit.sh` and `enforce/evidence-check.mjs` are executable.
- `.pstack/evidence.yml` has `strict: true`; `.github/workflows/evidence.yml` runs
  `evidence-check.mjs`; `.github/pull_request_template.md` has the mandatory pstack sections.
- This skill has Launch, Doctor, Drive, Evidence, Cleanup, and Helpers sections, a feature map index
  and feature files, and helper scripts.
- `scripts/check-templates.py` passes on the repo: required files exist, JSON templates parse,
  placeholders and registry/contract/systemd/nono shapes are present.

Exit 0 with all `PASS` lines means drive; exit 1 means fix or relaunch before driving.

## Drive

The feature map is [features/README.md](features/README.md). Baseline commands:

```sh
export VERIFY_RUN_ID=20261221-bootstrap-agentic-dev
bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor
bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive all
```

`drive all` runs, in order:

- `drive audit` — runs `bash scripts/audit.sh` on the repo and requires exit 0, `PASS: audit clean`,
  and no `FAIL` lines. Then in scratch copies it breaks the subagent ask invariant, moves the broad
  `external_directory` ask after the allows, writes invalid opencode JSON, removes a provenance
  layer, and injects a secret-like `apiKey` assignment; each must exit 1 with the specific `FAIL:`
  line.
- `drive templates` — runs `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .`
  and requires exit 0, `PASS: templates and docs check clean`, and no `FAIL` lines.
- `drive evidence` — runs `enforce/evidence-check.mjs` in a scratch fixture: accepts a complete PR
  body, rejects a body missing `## Visual proof`, accepts a strict commit with a resolvable
  `Evidence:` artifact, and rejects a strict commit without an `Evidence:` line.

Each drive requires a passing doctor log, writes one log per step into the evidence directory,
appends the command and expected/actual exit to `steps.tsv`, and appends assertions to
`assertions.log`. Rejection cases are expected exit 1 and must show the rejecting reason in the log.
Use the exact commands in the matching feature file; never weaken a journey to make it pass.

## Evidence

Proof artifacts live in `verification/artifacts/<RUN_ID>/` in this repo, outside the scratch
instance, so cleanup cannot remove them. Capture:

- The real action and resulting state: run the real `scripts/audit.sh` and the real evidence gate,
  not a mocked copy; show side effects and expected rejection output from scratch copies.
- Per-step logs with the exact command, stdout/stderr, and `exit=N`; `steps.tsv` records every step
  and expected/actual exit; `assertions.log` records PASS/FAIL assertions.
- An owner-viewable visual proof artifact under `visual-proof/` captured from real output with the
  pstack terminal proof helper:

  ```sh
  ~/.agents/pstack/enforce/capture-proof terminal \
    --input verification/artifacts/$VERIFY_RUN_ID/audit-pass.log \
    --out verification/artifacts/$VERIFY_RUN_ID/visual-proof/audit.png \
    --title "scripts/audit.sh PASS summary (exit 0)"
  ```

  Put a small `visual-proof/index.md` beside it naming what it shows, the capture command and
  timestamp, and any limits. The report embeds PNG files from that directory.
- Write the report after cleanup:

  ```sh
  export VERIFY_RUN_ID=20261221-bootstrap-agentic-dev
  bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh proof
  ```

  That writes `verification/artifacts/<RUN_ID>/report.md` with commands, exit codes, assertions,
  key output, visual proof, artifact paths, and a `NOT VERIFIED` section.

Proof standards: exercise the real audit and evidence gate; show both acceptance and rejection;
verify side effects by reading the mutated scratch state and the logged `FAIL:` line; never present
a skipped path as verified.

## Cleanup

```sh
export VERIFY_RUN_ID=20261221-bootstrap-agentic-dev
bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup
```

Cleanup removes only `/tmp/verify-bootstrap-agentic-dev-<RUN_ID>/` (scratch copy and state) and
leaves `verification/artifacts/<RUN_ID>/` intact. It refuses to remove an unexpected path, starts no
long-lived processes, and never kills by process name. After cleanup, `report.md`, logs, and visual
proof must still exist at the named evidence location.

## Helpers

All helpers live under `.agents/skills/verify-bootstrap-agentic-dev/scripts/` and are executable.

- `scripts/verify.sh launch` — create scratch copy and evidence dir; record tool versions.
- `scripts/verify.sh doctor` — read-only repo and scaffolding check; writes `doctor.log`.
- `scripts/verify.sh drive audit` — clean audit plus five negative fixture runs in scratch copies.
- `scripts/verify.sh drive templates` — template and doc structure check.
- `scripts/verify.sh drive evidence` — PR body and commit evidence acceptance/rejection fixtures.
- `scripts/verify.sh drive all` — run the three drives in order.
- `scripts/verify.sh cleanup` — remove scratch instance and confirm evidence survives.
- `scripts/verify.sh proof` — write `report.md` from recorded evidence and embed visual proof.
- `scripts/check-templates.py` — dependency-free structure checker for docs and templates.

Invoke them as shown above. Any helper that exits non-zero leaves its log in the evidence directory;
read that log before re-running.
