# Templates and docs

The starter templates under `templates/` and the docs under `docs/` carry the blueprint shape:
an OpenCode permissions/policies starter, a worker registry, an agent contract, user-level systemd
examples, and a pointer to `agent-sandbox`. The README carries the core technologies table and the
self-built tooling table. The check validates their structure and placeholders without touching the
network or a live host.

## Sub-features

- `required-files` checks all required docs (including the loop-first `docs/loop.md`), templates,
  `scripts/audit.sh`, and `provenance.json` exist.
- `json-valid` parses `templates/opencode/opencode.json`, `templates/opencode/cli.json`, and
  `provenance.json`.
- `opencode-shape` checks the four top-level sections and placeholder provider keys
  (`"${LITELLM_API_KEY}"` and `"none"`).
- `workers-shape` checks `default`, `[workers.<name>]`, `[roles]`, and `[projects]` in the registry.
- `agents-contract` checks the agent template covers finish condition, visual proof, fresh workers,
  branch and PR, evidence, host safety, sudo-request, nono denial handling, and skill routing.
- `systemd-placeholders` checks every unit example uses `%h` and has no literal home path.
- `nono-pointer` checks the nono README names `agent-sandbox`, `credgate`, `ask-answer`, and
  `sudo-request`.
- `readme-tables` checks `README.md` has the `Core technologies` table with the four expected columns
  and all eight technologies, the `Self-built tooling` table linking all seven repos with the three
  expected columns, and quick links to both section anchors.

## How to get to it (user POV)

- Read the docs from `README.md` quick links and the templates under `templates/`.
- Run `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` from the repo
  root for a read-only structure check.
- Run `VERIFY_RUN_ID=<id> bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive templates`
  to record the check in the evidence directory.

## Driving it with verify.sh

Preconditions:

- `VERIFY_RUN_ID` is set to a fresh id and `scripts/verify.sh launch` exited 0.
- `scripts/verify.sh doctor` exited 0 with all `PASS` lines.

- **Structure check.** Run
  `bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive templates`. The
  `templates` step exits 0 and `templates.log` contains
  `PASS: templates and docs check clean`.
- **No failure lines.** `assertions.log` records that `templates.log` has no `FAIL` lines.
- **Doctor overlap.** `doctor.log` also includes the check output and passes only when the check
  passes.

## Gotchas

- Templates intentionally use placeholders such as `<project>`, `<run-id>`, `<you>`, `$HOME`, and
  `%h`. Do not replace them with a real username or host path in the public repo.
- `templates/opencode/opencode.json` must keep the provider allowlist in sync with the `providers`
  map or `scripts/audit.sh` fails the provider invariant.
- `templates/agents/workers.toml` documents `[projects]` only in comments; the checker looks for the
  `[projects.` shape in the file text.
- Systemd examples use `%h` for home paths. A literal `/home/<name>/` fails both the template check
  and the audit sanitization check.
- The README table check matches the exact section headings, column headers, row counts, and GitHub
  links. Renaming a heading or adding a row requires updating the check and this feature file.
