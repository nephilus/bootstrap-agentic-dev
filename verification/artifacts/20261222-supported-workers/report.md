# bootstrap-agentic-dev verification proof run 20261222-supported-workers

- Repo: `bootstrap-agentic-dev` (blueprint repo)
- Skill: `.agents/skills/verify-bootstrap-agentic-dev/SKILL.md`
- Evidence dir: `verification/artifacts/20261222-supported-workers/`
- Proof command: `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh proof` (exit 0)
- Cleanup status: scratch instance removed; evidence preserved

## Commands and exit codes

| Step | Exact command | Expected exit | Actual exit | Log |
| --- | --- | --- | --- | --- |
| launch | `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch` | 0 | 0 | [launch.log](launch.log) |
| doctor | `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor` | 0 | 0 | [doctor.log](doctor.log) |
| audit-pass | `bash scripts/audit.sh` | 0 | 0 | [audit-pass.log](audit-pass.log) |
| audit-fail-invariant | `bash scripts/audit.sh` | 1 | 1 | [audit-fail-invariant.log](audit-fail-invariant.log) |
| audit-fail-ordering | `bash scripts/audit.sh` | 1 | 1 | [audit-fail-ordering.log](audit-fail-ordering.log) |
| audit-fail-json | `bash scripts/audit.sh` | 1 | 1 | [audit-fail-json.log](audit-fail-json.log) |
| audit-fail-provenance | `bash scripts/audit.sh` | 1 | 1 | [audit-fail-provenance.log](audit-fail-provenance.log) |
| audit-fail-secret | `bash scripts/audit.sh` | 1 | 1 | [audit-fail-secret.log](audit-fail-secret.log) |
| templates | `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` | 0 | 0 | [templates.log](templates.log) |
| evidence-pr-accept | `node enforce/evidence-check.mjs pr --repo . --body /tmp/verify-bootstrap-agentic-dev-20261222-supported-workers/scratch/pr-good.md` | 0 | 0 | [evidence-pr-accept.log](evidence-pr-accept.log) |
| evidence-pr-reject-quiet | `node enforce/evidence-check.mjs pr --repo . --body /tmp/verify-bootstrap-agentic-dev-20261222-supported-workers/scratch/pr-missing-visual.md` | 1 | 1 | [evidence-pr-reject-quiet.log](evidence-pr-reject-quiet.log) |
| evidence-git-init | `git -C . init -q` | 0 | 0 | [evidence-git-init.log](evidence-git-init.log) |
| evidence-git-add | `git -C . add -A` | 0 | 0 | [evidence-git-add.log](evidence-git-add.log) |
| evidence-commit-base | `git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m chore:\ fixture\ base` | 0 | 0 | [evidence-commit-base.log](evidence-commit-base.log) |
| evidence-commit-add | `git -C . add proof.txt` | 0 | 0 | [evidence-commit-add.log](evidence-commit-add.log) |
| evidence-commit-good | `git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m docs:\ fixture\ with\ evidence -m Evidence:\ artifact:\ README.md\ --\ fixture` | 0 | 0 | [evidence-commit-good.log](evidence-commit-good.log) |
| evidence-commit-accept | `node enforce/evidence-check.mjs commits --repo . --range 7b1337b885a4ed279b873224b5c2c0821d389b5a..HEAD --strict` | 0 | 0 | [evidence-commit-accept.log](evidence-commit-accept.log) |
| evidence-commit-add-bad | `git -C . add no-evidence.txt` | 0 | 0 | [evidence-commit-add-bad.log](evidence-commit-add-bad.log) |
| evidence-commit-bad | `git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m docs:\ fixture\ without\ evidence` | 0 | 0 | [evidence-commit-bad.log](evidence-commit-bad.log) |
| evidence-commit-reject | `node enforce/evidence-check.mjs commits --repo . --range 1584e409b3fe445f50bd0512ee558b368a22f14b..HEAD --strict` | 1 | 1 | [evidence-commit-reject.log](evidence-commit-reject.log) |
| cleanup | `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup` | 0 | 0 | [cleanup.log](cleanup.log) |

## Assertions

```text
PASS launch created scratch copy and evidence dir
PASS repo audit exits 0 with PASS summary
PASS repo audit has no FAIL lines
PASS audit fails when subagent ask invariant breaks
PASS audit fails when broad ask order invariant breaks
PASS audit fails when opencode template is invalid JSON
PASS audit fails when a provenance layer is removed
PASS audit fails when a secret-like value is injected
PASS template and doc structure checks pass
PASS template and doc checks have no FAIL lines
PASS PR evidence gate accepts complete fixture
PASS PR evidence gate rejects missing Visual proof
PASS strict commit evidence accepts resolvable artifact
PASS strict commit evidence rejects commit without Evidence line
PASS scratch instance removed by cleanup
PASS evidence survived cleanup
```

## Key output

### assertions.log

```text
PASS launch created scratch copy and evidence dir
PASS repo audit exits 0 with PASS summary
PASS repo audit has no FAIL lines
PASS audit fails when subagent ask invariant breaks
PASS audit fails when broad ask order invariant breaks
PASS audit fails when opencode template is invalid JSON
PASS audit fails when a provenance layer is removed
PASS audit fails when a secret-like value is injected
PASS template and doc structure checks pass
PASS template and doc checks have no FAIL lines
PASS PR evidence gate accepts complete fixture
PASS PR evidence gate rejects missing Visual proof
PASS strict commit evidence accepts resolvable artifact
PASS strict commit evidence rejects commit without Evidence line
PASS scratch instance removed by cleanup
PASS evidence survived cleanup
```

### audit-fail-invariant.log

```text
$ bash scripts/audit.sh
PASS: templates/opencode/opencode.json is valid JSON object
PASS: templates/opencode/cli.json is valid JSON with a plugins list
PASS: providers map is present and non-empty
PASS: permissions list is present and non-empty
PASS: policies list is present and non-empty
PASS: provider.use has broad deny before specific allows covering every declared provider
FAIL: permissions do not resolve subagent * to ask
PASS: tool.use hard denies present for git push, git commit, rm, and sudo
PASS: broad external_directory * ask precedes specific allows
PASS: sensitive external_directory paths resolve to ask
PASS: read rules ask for .env and SSH paths
PASS: webfetch resolves to allow
PASS: allowed MCP tool prefix permission present
PASS: mcp.use, plugin.use, and websearch.use allowlists have broad deny before specific allows
PASS: reviewer subagent denies shell, edit, and nested subagent
PASS: provenance lists all required layer repos
PASS: every provenance layer has repo, role, and hex commit SHA
PASS: provenance has generated_at
PASS: provenance sources note says this repo is the blueprint, not the layer repos
PASS: provenance references resolve to existing files and listed layer repos
PASS: repo is secret-free (29 text files scanned)
PASS: repo is sanitized: no personal home paths or private IPs (29 text files scanned)
FAIL: audit found 1 failing check(s) out of 22
exit=1 (expected=1)
```

### audit-fail-json.log

```text
$ bash scripts/audit.sh
FAIL: templates/opencode/opencode.json invalid: templates/opencode/opencode.json: invalid JSON (Expecting property name enclosed in double quotes: line 1 column 2 (char 1))
PASS: templates/opencode/cli.json is valid JSON with a plugins list
PASS: provenance lists all required layer repos
PASS: every provenance layer has repo, role, and hex commit SHA
PASS: provenance has generated_at
PASS: provenance sources note says this repo is the blueprint, not the layer repos
PASS: provenance references resolve to existing files and listed layer repos
PASS: repo is secret-free (29 text files scanned)
PASS: repo is sanitized: no personal home paths or private IPs (29 text files scanned)
FAIL: audit found 1 failing check(s) out of 9
exit=1 (expected=1)
```

### audit-fail-ordering.log

```text
$ bash scripts/audit.sh
PASS: templates/opencode/opencode.json is valid JSON object
PASS: templates/opencode/cli.json is valid JSON with a plugins list
PASS: providers map is present and non-empty
PASS: permissions list is present and non-empty
PASS: policies list is present and non-empty
PASS: provider.use has broad deny before specific allows covering every declared provider
PASS: permissions resolve subagent * to ask (last match wins)
PASS: tool.use hard denies present for git push, git commit, rm, and sudo
FAIL: broad external_directory * ask missing or does not precede specific allows
PASS: sensitive external_directory paths resolve to ask
PASS: read rules ask for .env and SSH paths
PASS: webfetch resolves to allow
PASS: allowed MCP tool prefix permission present
PASS: mcp.use, plugin.use, and websearch.use allowlists have broad deny before specific allows
PASS: reviewer subagent denies shell, edit, and nested subagent
PASS: provenance lists all required layer repos
PASS: every provenance layer has repo, role, and hex commit SHA
PASS: provenance has generated_at
PASS: provenance sources note says this repo is the blueprint, not the layer repos
PASS: provenance references resolve to existing files and listed layer repos
PASS: repo is secret-free (29 text files scanned)
PASS: repo is sanitized: no personal home paths or private IPs (29 text files scanned)
FAIL: audit found 1 failing check(s) out of 22
exit=1 (expected=1)
```

### audit-fail-provenance.log

```text
$ bash scripts/audit.sh
PASS: templates/opencode/opencode.json is valid JSON object
PASS: templates/opencode/cli.json is valid JSON with a plugins list
PASS: providers map is present and non-empty
PASS: permissions list is present and non-empty
PASS: policies list is present and non-empty
PASS: provider.use has broad deny before specific allows covering every declared provider
PASS: permissions resolve subagent * to ask (last match wins)
PASS: tool.use hard denies present for git push, git commit, rm, and sudo
PASS: broad external_directory * ask precedes specific allows
PASS: sensitive external_directory paths resolve to ask
PASS: read rules ask for .env and SSH paths
PASS: webfetch resolves to allow
PASS: allowed MCP tool prefix permission present
PASS: mcp.use, plugin.use, and websearch.use allowlists have broad deny before specific allows
PASS: reviewer subagent denies shell, edit, and nested subagent
FAIL: provenance missing layers: hc-tidy
PASS: every provenance layer has repo, role, and hex commit SHA
PASS: provenance has generated_at
PASS: provenance sources note says this repo is the blueprint, not the layer repos
FAIL: provenance reference failures: docs/loop.md references unknown layer hc-tidy; docs/architecture.md references unknown layer hc-tidy; docs/workflow.md references unknown layer hc-tidy; docs/auditing.md references unknown layer hc-tidy; templates/systemd/tidy.service references unknown layer hc-tidy; unreferenced layers: hc-tidy
PASS: repo is secret-free (29 text files scanned)
PASS: repo is sanitized: no personal home paths or private IPs (29 text files scanned)
FAIL: audit found 2 failing check(s) out of 22
exit=1 (expected=1)
```

### audit-fail-secret.log

```text
$ bash scripts/audit.sh
PASS: templates/opencode/opencode.json is valid JSON object
PASS: templates/opencode/cli.json is valid JSON with a plugins list
PASS: providers map is present and non-empty
PASS: permissions list is present and non-empty
PASS: policies list is present and non-empty
PASS: provider.use has broad deny before specific allows covering every declared provider
PASS: permissions resolve subagent * to ask (last match wins)
PASS: tool.use hard denies present for git push, git commit, rm, and sudo
PASS: broad external_directory * ask precedes specific allows
PASS: sensitive external_directory paths resolve to ask
PASS: read rules ask for .env and SSH paths
PASS: webfetch resolves to allow
PASS: allowed MCP tool prefix permission present
PASS: mcp.use, plugin.use, and websearch.use allowlists have broad deny before specific allows
PASS: reviewer subagent denies shell, edit, and nested subagent
PASS: provenance lists all required layer repos
PASS: every provenance layer has repo, role, and hex commit SHA
PASS: provenance has generated_at
PASS: provenance sources note says this repo is the blueprint, not the layer repos
PASS: provenance references resolve to existing files and listed layer repos
FAIL: secret-like findings: leak.txt:1 (secret-like assignment to apiKey)
PASS: repo is sanitized: no personal home paths or private IPs (30 text files scanned)
FAIL: audit found 1 failing check(s) out of 22
exit=1 (expected=1)
```

### audit-pass.log

```text
$ bash scripts/audit.sh
PASS: templates/opencode/opencode.json is valid JSON object
PASS: templates/opencode/cli.json is valid JSON with a plugins list
PASS: providers map is present and non-empty
PASS: permissions list is present and non-empty
PASS: policies list is present and non-empty
PASS: provider.use has broad deny before specific allows covering every declared provider
PASS: permissions resolve subagent * to ask (last match wins)
PASS: tool.use hard denies present for git push, git commit, rm, and sudo
PASS: broad external_directory * ask precedes specific allows
PASS: sensitive external_directory paths resolve to ask
PASS: read rules ask for .env and SSH paths
PASS: webfetch resolves to allow
PASS: allowed MCP tool prefix permission present
PASS: mcp.use, plugin.use, and websearch.use allowlists have broad deny before specific allows
PASS: reviewer subagent denies shell, edit, and nested subagent
PASS: provenance lists all required layer repos
PASS: every provenance layer has repo, role, and hex commit SHA
PASS: provenance has generated_at
PASS: provenance sources note says this repo is the blueprint, not the layer repos
PASS: provenance references resolve to existing files and listed layer repos
PASS: repo is secret-free (164 text files scanned)
PASS: repo is sanitized: no personal home paths or private IPs (164 text files scanned)
PASS: audit clean (22 checks passed)

exit=0 (expected=0)
```

### cleanup.log

```text
$ VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup
PASS scratch instance removed: /tmp/verify-bootstrap-agentic-dev-20261222-supported-workers
PASS evidence survived cleanup: verification/artifacts/20261222-supported-workers/
evidence files:
assertions.log
audit-fail-invariant.log
audit-fail-json.log
audit-fail-ordering.log
audit-fail-provenance.log
audit-fail-secret.log
audit-pass.log
cleanup.log
doctor.log
evidence-commit-accept.log
evidence-commit-add-bad.log
evidence-commit-add.log
evidence-commit-bad.log
evidence-commit-base.log
evidence-commit-good.log
evidence-commit-reject.log
evidence-git-add.log
evidence-git-init.log
evidence-pr-accept.log
evidence-pr-reject-quiet.log
launch.log
steps.tsv
templates.log
visual-proof/audit.png
visual-proof/index.md
exit=0
```

### doctor.log

```text
PASS scratch repo copy exists and is separate from the repo
PASS evidence dir exists
PASS python3 on PATH
PASS node on PATH
PASS node version >= 18
PASS git on PATH
PASS scripts/audit.sh executable
PASS enforce/evidence-check.mjs executable
PASS .pstack/evidence.yml strict: true
PASS evidence workflow runs evidence-check.mjs
PASS PR template has mandatory pstack sections
PASS SKILL.md has Launch section
PASS SKILL.md has Doctor section
PASS SKILL.md has Drive section
PASS SKILL.md has Evidence section
PASS SKILL.md has Cleanup section
PASS SKILL.md has Helpers section
PASS feature map index and at least one feature file present
PASS verification helper scripts present
PASS: required file exists: README.md
PASS: required file exists: docs/loop.md
PASS: required file exists: docs/architecture.md
PASS: required file exists: docs/authority-model.md
PASS: required file exists: docs/permissions.md
PASS: required file exists: docs/workflow.md
PASS: required file exists: docs/auditing.md
PASS: required file exists: templates/opencode/opencode.json
PASS: required file exists: templates/opencode/cli.json
PASS: required file exists: templates/agents/AGENTS.md
PASS: required file exists: templates/agents/workers.toml
PASS: required file exists: templates/systemd/agent-hook.service
PASS: required file exists: templates/systemd/local-web-client.service
PASS: required file exists: templates/systemd/tidy.service
PASS: required file exists: templates/systemd/tidy.timer
PASS: required file exists: templates/nono/README.md
PASS: required file exists: scripts/audit.sh
PASS: required file exists: provenance.json
PASS: valid JSON: templates/opencode/opencode.json
PASS: valid JSON: templates/opencode/cli.json
PASS: valid JSON: provenance.json
PASS: opencode template has providers/permissions/policies/agents
PASS: opencode template uses placeholder provider API key
PASS: opencode template uses literal none for local provider
PASS: workers.toml has default
PASS: workers.toml has [workers.<name>]
PASS: workers.toml has [roles]
PASS: workers.toml documents [projects] override shape
PASS: AGENTS template covers finish condition
PASS: AGENTS template covers visual proof
PASS: AGENTS template covers fresh workers
PASS: AGENTS template covers branch and PR
PASS: AGENTS template covers evidence gate
PASS: AGENTS template covers host safety
PASS: AGENTS template covers sudo-request
PASS: AGENTS template covers nono denial handling
PASS: AGENTS template covers skill routing
PASS: templates/systemd/agent-hook.service uses %h placeholder
PASS: templates/systemd/agent-hook.service has no literal home path
PASS: templates/systemd/local-web-client.service uses %h placeholder
PASS: templates/systemd/local-web-client.service has no literal home path
PASS: templates/systemd/tidy.service uses %h placeholder
PASS: templates/systemd/tidy.service has no literal home path
PASS: templates/systemd/tidy.timer uses %h placeholder
PASS: templates/systemd/tidy.timer has no literal home path
PASS: templates/nono/README.md mentions agent-sandbox
PASS: templates/nono/README.md mentions credgate
PASS: templates/nono/README.md mentions ask-answer
PASS: templates/nono/README.md mentions sudo-request
PASS: README Core technologies has the four-column table with all eight technologies
PASS: README Self-built tooling has the three-column table linking all seven repos
PASS: README quick links point to the Core technologies and Self-built tooling anchors
PASS: templates and docs check clean (52 checks passed)
PASS template and doc structure checks pass
exit=0
```

### evidence-commit-accept.log

```text
$ node enforce/evidence-check.mjs commits --repo . --range 7b1337b885a4ed279b873224b5c2c0821d389b5a..HEAD --strict
evidence OK
exit=0 (expected=0)
```

### evidence-commit-add-bad.log

```text
$ git -C . add no-evidence.txt
exit=0 (expected=0)
```

### evidence-commit-add.log

```text
$ git -C . add proof.txt
exit=0 (expected=0)
```

### evidence-commit-bad.log

```text
$ git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m docs:\ fixture\ without\ evidence
exit=0 (expected=0)
```

### evidence-commit-base.log

```text
$ git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m chore:\ fixture\ base
exit=0 (expected=0)
```

### evidence-commit-good.log

```text
$ git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m docs:\ fixture\ with\ evidence -m Evidence:\ artifact:\ README.md\ --\ fixture
exit=0 (expected=0)
```

### evidence-commit-reject.log

```text
$ node enforce/evidence-check.mjs commits --repo . --range 1584e409b3fe445f50bd0512ee558b368a22f14b..HEAD --strict
FAIL: 4fb067c91a25 (docs: fixture without evidence): strict mode requires an Evidence: line
exit=1 (expected=1)
```

### evidence-git-add.log

```text
$ git -C . add -A
exit=0 (expected=0)
```

### evidence-git-init.log

```text
$ git -C . init -q
exit=0 (expected=0)
```

### evidence-pr-accept.log

```text
$ node enforce/evidence-check.mjs pr --repo . --body /tmp/verify-bootstrap-agentic-dev-20261222-supported-workers/scratch/pr-good.md
evidence OK
exit=0 (expected=0)
```

### evidence-pr-reject-quiet.log

```text
$ node enforce/evidence-check.mjs pr --repo . --body /tmp/verify-bootstrap-agentic-dev-20261222-supported-workers/scratch/pr-missing-visual.md
FAIL: missing or empty "## Visual proof" section
exit=1 (expected=1)
```

### launch.log

```text
$ VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch
exit=0 (expected=0)
```

### templates.log

```text
$ python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .
PASS: required file exists: README.md
PASS: required file exists: docs/loop.md
PASS: required file exists: docs/architecture.md
PASS: required file exists: docs/authority-model.md
PASS: required file exists: docs/permissions.md
PASS: required file exists: docs/workflow.md
PASS: required file exists: docs/auditing.md
PASS: required file exists: templates/opencode/opencode.json
PASS: required file exists: templates/opencode/cli.json
PASS: required file exists: templates/agents/AGENTS.md
PASS: required file exists: templates/agents/workers.toml
PASS: required file exists: templates/systemd/agent-hook.service
PASS: required file exists: templates/systemd/local-web-client.service
PASS: required file exists: templates/systemd/tidy.service
PASS: required file exists: templates/systemd/tidy.timer
PASS: required file exists: templates/nono/README.md
PASS: required file exists: scripts/audit.sh
PASS: required file exists: provenance.json
PASS: valid JSON: templates/opencode/opencode.json
PASS: valid JSON: templates/opencode/cli.json
PASS: valid JSON: provenance.json
PASS: opencode template has providers/permissions/policies/agents
PASS: opencode template uses placeholder provider API key
PASS: opencode template uses literal none for local provider
PASS: workers.toml has default
PASS: workers.toml has [workers.<name>]
PASS: workers.toml has [roles]
PASS: workers.toml documents [projects] override shape
PASS: AGENTS template covers finish condition
PASS: AGENTS template covers visual proof
PASS: AGENTS template covers fresh workers
PASS: AGENTS template covers branch and PR
PASS: AGENTS template covers evidence gate
PASS: AGENTS template covers host safety
PASS: AGENTS template covers sudo-request
PASS: AGENTS template covers nono denial handling
PASS: AGENTS template covers skill routing
PASS: templates/systemd/agent-hook.service uses %h placeholder
PASS: templates/systemd/agent-hook.service has no literal home path
PASS: templates/systemd/local-web-client.service uses %h placeholder
PASS: templates/systemd/local-web-client.service has no literal home path
PASS: templates/systemd/tidy.service uses %h placeholder
PASS: templates/systemd/tidy.service has no literal home path
PASS: templates/systemd/tidy.timer uses %h placeholder
PASS: templates/systemd/tidy.timer has no literal home path
PASS: templates/nono/README.md mentions agent-sandbox
PASS: templates/nono/README.md mentions credgate
PASS: templates/nono/README.md mentions ask-answer
PASS: templates/nono/README.md mentions sudo-request
PASS: README Core technologies has the four-column table with all eight technologies
PASS: README Self-built tooling has the three-column table linking all seven repos
PASS: README quick links point to the Core technologies and Self-built tooling anchors
PASS: templates and docs check clean (52 checks passed)

exit=0 (expected=0)
```

## Visual proof

- ![audit.png](visual-proof/audit.png)
- [index.md](visual-proof/index.md)

## Artifact paths

- `verification/artifacts/20261222-supported-workers/assertions.log`
- `verification/artifacts/20261222-supported-workers/audit-fail-invariant.log`
- `verification/artifacts/20261222-supported-workers/audit-fail-json.log`
- `verification/artifacts/20261222-supported-workers/audit-fail-ordering.log`
- `verification/artifacts/20261222-supported-workers/audit-fail-provenance.log`
- `verification/artifacts/20261222-supported-workers/audit-fail-secret.log`
- `verification/artifacts/20261222-supported-workers/audit-pass.log`
- `verification/artifacts/20261222-supported-workers/cleanup.log`
- `verification/artifacts/20261222-supported-workers/doctor.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-accept.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-add-bad.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-add.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-bad.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-base.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-good.log`
- `verification/artifacts/20261222-supported-workers/evidence-commit-reject.log`
- `verification/artifacts/20261222-supported-workers/evidence-git-add.log`
- `verification/artifacts/20261222-supported-workers/evidence-git-init.log`
- `verification/artifacts/20261222-supported-workers/evidence-pr-accept.log`
- `verification/artifacts/20261222-supported-workers/evidence-pr-reject-quiet.log`
- `verification/artifacts/20261222-supported-workers/launch.log`
- `verification/artifacts/20261222-supported-workers/steps.tsv`
- `verification/artifacts/20261222-supported-workers/templates.log`
- `verification/artifacts/20261222-supported-workers/visual-proof/audit.png`
- `verification/artifacts/20261222-supported-workers/visual-proof/index.md`

## Doc diff summary

Docs commit `26718a5` updates the supported worker harness set: pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems), all resolved from `$HOME/.agents/workers.toml` and launched inside the shared nono profile through their shims. The docs describe the pattern and do not claim the host rollout is applied.

- `templates/agents/workers.toml`: added sanitized `[workers.worker-c]` block for the sandboxed Antigravity CLI (`agy`) harness; notes map worker-a to pi and worker-b to omp.
- `README.md`: loop diagram `[2]` now lists `pi/omp/agy`; Core technologies harness row and Self-built tooling `agent-sandbox` row name the harness set.
- `docs/architecture.md`: worker selection paragraph and sandboxed worker section name the harness set and nono shim pattern.
- `docs/loop.md`: loop diagram `[2]`, launch step tooling owner, core technologies bullet, and tooling map row name the harness set.
- `docs/workflow.md`: launch step names the harness set and shim pattern.
- `docs/authority-model.md`: worker lane row and sandboxed worker bullet name the harness set and shim pattern.
- `templates/agents/AGENTS.md`: worker delegation rule names the harness set and shim pattern.

## Gate commands and results

| Command | Result |
| --- | --- |
| `bash scripts/audit.sh` | exit 0, `PASS: audit clean (22 checks passed)` |
| `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch` | exit 0 |
| `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor` | exit 0, 20 PASS lines |
| `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive all` | exit 0, 14 drive assertions PASS, 21 logged steps including negative audit and evidence fixtures |
| `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup` | exit 0, scratch instance removed, evidence preserved |
| `VERIFY_RUN_ID=20261222-supported-workers bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh proof` | exit 0, wrote this report |
| `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` | exit 0, `evidence OK` |
| `~/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh --ship .` | exit 0, `READY: . (ship mode)` |
| `python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .` | exit 0, `PASS: templates and docs check clean (52 checks passed)` |

Visual proof: `visual-proof/audit.png`, terminal capture of `audit-pass.log`; see `visual-proof/index.md`.

## NOT VERIFIED

- Layer repo internals and live host systemd/config state are out of scope for this blueprint repo. The audit validates template invariants, provenance references, and local hygiene; it does not fetch remote SHAs or prove a live deployment.
- No privileged, bubblewrap, container, or VM checks were required or attempted; none were run.
