# bootstrap-agentic-dev

Blueprint for an agentic development setup organized around one loop: an owner brief or issue becomes a verified, merged change, recorded in the ledger and reflected on the standing board, before the next unit starts. The unsandboxed Chief coordinates on the host. Each work unit gets a fresh sandboxed worker, then a separate fresh verifier, and every commit and PR carries mechanical evidence. This repo documents the loop, the core technologies behind it, the tooling that owns each step, sanitized starter templates, an audit script, and links to the layer repos that own the implementation.

Status: blueprint. The layer repos own implementation; this repo owns the explanation and starter shape.

## Loop at a glance

```text
Owner brief / issue
     |  standing rules: AGENTS.md thin TOC + $HOME/.agents/docs/*, MEMORY.md
     v
[1] Triage + readiness gate --- chief-dispatch skill, check-repo-ready.sh, verify-<app>
     v
[2] Fresh brief + launch --- workers.toml registry, moshi-hook chief launch, pi/omp
     v
[3] Implement in nono --- nono profile, credgate proxy + ask queue, sudo-request, watch start
     v
[4] Evidence + verifier --- fresh verifier agent, verify-<app> harness, capture-proof, evidence gate
     v
[5] PR + CI gates --- evidence-check.mjs (commit + PR), GitHub Actions, pull_request_template
     v
[6] Merge + record-land --- chief-ops record-land, state.json ledger, board + history
     v
[7] Teardown + board --- hc kill/rm, hc-tidy backstop, watch stop, project-update, handoff
     v
Next unit / daily 09:00 review --- DAILY-REVIEW.md, board cleanup, MEMORY.md rationalization
```

The full loop with commands, owners, and state per step is in [docs/loop.md](docs/loop.md). The architecture and layer ownership are in [docs/architecture.md](docs/architecture.md).

## Quick links

- [docs/loop.md](docs/loop.md) - the agentic development loop end to end, the tooling that supports each step, core technologies, and the tooling map.
- [Core technologies](docs/loop.md#core-technologies) - nono sandbox, credgate proxy and ask queue, Pi harness, Moshi/hc multiplexer, pstack evidence, chief-ops ledger, GitHub forge and Actions, and plain-file state formats.
- [docs/architecture.md](docs/architecture.md) - layers, data flow, and why each piece exists.
- [Chief support tooling](docs/architecture.md#chief-support-tooling): the self-built layer repos, each with a GitHub link and one line on what it provides to the Chief.
- [docs/authority-model.md](docs/authority-model.md) - Chief, sandboxed worker, and VM/rollout verifier lanes; root `sudo-request` flow.
- [docs/permissions.md](docs/permissions.md) - OpenCode permissions and policies starter, hard-deny rules, and how to audit them.
- [docs/workflow.md](docs/workflow.md) - repo-readiness gate, fresh-worker brief, launch, verifier, PR gates, merge, record-land, teardown, board update.
- [docs/auditing.md](docs/auditing.md) - periodic drift, policy, provenance, and secret audits and how to run `scripts/audit.sh`.
- [templates/opencode/](templates/opencode/) - sanitized `opencode.json` permissions/policies starter and `cli.json` plugin shape.
- [templates/agents/](templates/agents/) - sanitized `AGENTS.md` agent contract and `workers.toml` registry.
- [templates/systemd/](templates/systemd/) - user-level unit examples for a hook daemon, a loopback web client, and a tidy timer.
- [templates/nono/](templates/nono/) - pointer to the `agent-sandbox` repo for profile schema, credgate, and ask queue.
- [scripts/audit.sh](scripts/audit.sh) - self-contained policy, provenance, and secret audit.
- [provenance.json](provenance.json) - layer repos and the commits this blueprint was read from.
- [.agents/skills/verify-bootstrap-agentic-dev/SKILL.md](.agents/skills/verify-bootstrap-agentic-dev/SKILL.md) - repo verification skill and feature map.

## Run the audit

```sh
bash scripts/audit.sh
```

It exits 0 when `templates/opencode/opencode.json` is valid and keeps the policy invariants, `provenance.json` references resolve to the listed layer repos, and the repo is secret-free with sanitized paths. Any failure prints `FAIL:` and exits non-zero.

## What to adapt

- Host-specific paths: replace `$HOME` and `<project>` placeholders with your home and repo layout; keep paths out of committed docs and units where possible.
- Worker commands: point `templates/agents/workers.toml` at the agent commands installed on your host and choose the default, role, and project mappings.
- Sandbox profile and proxy: install `agent-sandbox` and adapt `host/agent-profile.json`, `host/credgate.policy.json`, and the systemd units to your filesystem, network, and credential routes.
- Permissions starter: start from `templates/opencode/opencode.json`, keep the hard denies and ask rules, and add only the provider, MCP, plugin, and websearch allowlist entries you actually use.
- Evidence scaffolding: copy `.pstack/evidence.yml`, `enforce/evidence-check.mjs`, `.github/workflows/evidence.yml`, and `.github/pull_request_template.md` into every project repo before work starts.
- Verification skill: replace `.agents/skills/verify-bootstrap-agentic-dev/` with a `verify-<app>` skill for your app that launches the real surface, drives mapped features, captures artifacts, and cleans up.
- Provenance: update `provenance.json` with the SHAs you actually read and the layers your docs reference; `scripts/audit.sh` checks the references resolve.
- Notification and pane tooling: wire your multiplexer daemon and board/ledger integration; the workflow assumes launch, completion notification, pane teardown, and a file-backed board.
