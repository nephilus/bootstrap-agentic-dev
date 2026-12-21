# Audit script

`scripts/audit.sh` is the repo's self-contained audit. It validates `templates/opencode/opencode.json`
and its policy invariants, checks `provenance.json` references resolve to the listed layer repos, and
scans the repo for secret-like content, personal home paths, and private IPs. It prints one `PASS:` or
`FAIL:` line per check, a summary, and exits non-zero on any failure.

## Sub-features

- `audit-clean` runs on the repo and exits 0 with `PASS: audit clean` and no `FAIL` lines.
- `audit-invariant` changes `subagent` from `ask` to `allow` in a scratch copy and rejects with a
  `FAIL:` line naming the subagent rule.
- `audit-ordering` moves the broad `external_directory` `*` ask after the specific allows and rejects
  with the ordering failure.
- `audit-json` writes invalid JSON to the scratch template and rejects the parse failure.
- `audit-provenance` removes a layer from `provenance.json` and rejects the missing layer.
- `audit-secret` injects a secret-like `apiKey` assignment and rejects it in the secret scan.

## How to get to it (user POV)

- From the repo root run `bash scripts/audit.sh` and read the `PASS:`/`FAIL:` lines and summary.
- Copy the repo to a scratch directory, mutate one file, and rerun `bash scripts/audit.sh` to see the
  failure path.
- Run `VERIFY_RUN_ID=<id> bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive audit`
  to run the positive and negative cases with logs and assertions.

## Driving it with verify.sh

Preconditions:

- `VERIFY_RUN_ID` is set to a fresh id and `scripts/verify.sh launch` exited 0.
- `scripts/verify.sh doctor` exited 0 with all `PASS` lines.

- **Clean audit.** Run
  `bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive audit`. The
  `audit-pass` step exits 0, `audit-pass.log` contains `PASS: audit clean`, and `assertions.log`
  records no `FAIL` lines.
- **Broken invariant.** The same drive runs `audit-fail-invariant` in the scratch copy and expects
  exit 1 with `FAIL: permissions do not resolve subagent * to ask`.
- **Broken ordering.** It runs `audit-fail-ordering` and expects exit 1 with the ordering failure.
- **Invalid JSON.** It runs `audit-fail-json` and expects exit 1 with the invalid JSON failure.
- **Broken provenance.** It runs `audit-fail-provenance` and expects exit 1 with the missing layer.
- **Injected secret.** It runs `audit-fail-secret` and expects exit 1 with `secret-like assignment`.

## Gotchas

- Run through `bash scripts/audit.sh`; direct execution needs the executable bit (kept in git).
- The audit skips `.git` and binary image files; it reads text files only.
- Placeholder values (`"none"`, `"${PROVIDER_API_KEY}"`) are allowed. A literal secret-like value of
  eight or more characters assigned to `apiKey`, `token`, `password`, or similar fails.
- Personal home paths are expected to use `$HOME` or `%h`; literal `/home/<user>/` fails the
  sanitization check.
- The audit does not reach the network. It checks provenance structure and file references, not
  whether a remote layer repo still has the recorded SHA.
