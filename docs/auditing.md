# Auditing the setup

The setup spans host config, templates, layer repos, services, and docs. Drift is normal: a live profile gets a narrow grant, a plugin list changes, a layer repo moves, or a doc keeps an old path. Audit periodically and after any host change, layer-repo merge, or policy edit.

## What to check

### 1. Config drift against layer repos

Compare the live config with the layer repo sources:

- Sandbox profile and credential proxy policy: live installed profile and policy versus `agent-sandbox` canonical files. Validate the profile with the sandbox validator and diff the installed policy against the repo copy.
- Worker shims: live worker commands versus the shim sources in `agent-sandbox`. Confirm the shim path resolves to the sandbox wrapper, not directly to the agent binary.
- Chief rules and notes: shared `AGENTS.md`, the docs under `$HOME/.agents/docs/`, the Chief note `$HOME/.moshi/chief/MEMORY.md`, and the worker registry versus the templates and contracts in this repo and `chief-ops`. `AGENTS.md` is a thin table of contents (about 4.9 KB, down from about 14.2 KB): operating detail lives in `howwework.md`, `routing.md`, `harness-pi-omp.md`, and `harness-opencode.md`. `MEMORY.md` is the non-transactional why/how note (about 7.7 KB) and carries no board snapshots, PR/SHA/CI status, or dated session logs.
- Permissions starter: live TUI config versus `templates/opencode/opencode.json`; check rule order and allowlists, not only that both parse.

Drift looks like: a live rule that no longer matches the template, a profile grant with no documented reason, a provider or MCP server in the live config without a matching policy allow, a plugin loaded from an unapproved path, or a worker command that bypasses the shim.

### 2. Service and timer liveness

For each user-level agent service and timer:

```sh
systemctl --user list-units --type=service --state=running
systemctl --user list-timers --all
systemctl --user is-active <service>
journalctl --user -u <service> --since "-24 hours" --no-pager
```

Check that the hook/multiplexer daemon, credential proxy/ask gateway, local web client, and tidy timer are active or intentionally stopped. Read the last failure lines if a service restarted. A timer that fired without writing a log, or a service in `failed` state, is drift.

Worker-only watchers follow dispatch activity: with a worker active, the `credgate ask-queue` watcher (every 30s, running `ask-answer.sh auto`) and the `nono policy requests` watcher (every 1m) should be armed and labelled; with no worker, both should be stopped. `chief-ops watch start|stop` owns this and defaults to a `--for 2h` expiry fallback. Finding either watcher running with a 24h window while no worker is active is drift.

Permissions drift in units looks like: a hard-coded personal home path instead of `%h`, a secret in `Environment=` or `ExecStart=`, a missing `NoNewPrivileges=yes` where the service does not need privilege, or an `EnvironmentFile` that is world-readable.

### 3. Policy invariants

Run the repo audit and also inspect the effective live rules:

```sh
bash scripts/audit.sh
```

Invariants to keep:

- Broad `*` ask or deny rules precede specific allows.
- Sensitive asks (`*.env`, SSH paths, `gh` config, agent state) sit after broad allows so last-match-wins resolves them to `ask`.
- `subagent` resolves to `ask`.
- `tool.use` hard denies exist for `git push`, `git commit`, `rm`, and `sudo`.
- Provider, MCP, plugin, and websearch policies have a broad deny followed by explicit allowlists.
- Sandbox and proxy hard denies cover secrets, proxy state, agent state, keyrings, and credential stores.
- Secrets are never present on command lines, in environment variables passed to workers, in ask or sudo request files, or in committed docs.

Drift looks like: a broad allow appended after a sensitive ask, a new provider/MCP server without a policy allow, a plugin allow added without a matching loaded plugin, or a hard deny removed to make a test pass.

### 4. State files and board shape

Check the current state paths:

- `$HOME/.local/state/omp-project-status/board.json` is the single standing board (one row per standing project plus one operations row, updated in place). `board-history.db` sits beside it as SQLite built on Node's `node:sqlite`, holding at most the newest 100 events; every board mutation appends one row and prunes in the same transaction.
- `$HOME/.local/state/chief-ops/state.json` is the slim workflow ledger: merged PR number and SHA, maintenance cadence and outcomes, pending user-visible PRs, and override records. `chief-ops state validate` passes.
- `chief-ops board render`, `chief-ops project-update`, and `chief-ops handoff render` read the single standing `board.json`; the default note path is `MEMORY.md`.
- An `events.jsonl` in either state directory, or a `board` key inside `state.json`, is drift from the old store shape and should be removed. The board is a projection, the ledger is the local source of truth for landing and maintenance facts, and the forge remains the source of truth for merged PRs, SHAs, CI, and verifier verdicts.

The daily 09:00 Chief review (`$HOME/.moshi/chief/DAILY-REVIEW.md`) writes `$HOME/.moshi/chief/reviews/<YYYY-MM-DD>.md`, cleans the board to exactly one pending row per standing project plus one reminders row, and rationalizes `MEMORY.md` (no board snapshots, PR/SHA/CI status, or dated session logs in it).

### 5. Provenance SHAs

`provenance.json` records the layer repo commits this blueprint was read from and maps each document to the layer repos it references. Check each listed commit still exists in the layer repo and that the referenced behavior still matches the doc:

```sh
for repo in agent-sandbox chief-ops pstack-setup omp-project-status opencode-project-status hc-tidy; do
  printf '%s ' "$repo"
  git -C "$HOME/Work/$repo" rev-parse --short HEAD
done
```

If a layer moved in a way that changes the blueprint, update `provenance.json` and the affected docs together. `scripts/audit.sh` verifies every reference file exists and names only layers listed in `layers`; it does not reach the network, so it cannot prove the commit SHA is still current.

### 6. Stale docs

Search for placeholders left behind, old paths, old hostnames, old repo names, and statements that contradict the current authority model:

```sh
grep -RInE 'TODO|FIXME|<project>|<run-id>|<you>' docs templates README.md
grep -RIn '/home/' docs templates README.md
grep -RInE '([0-9]{1,3}\.){3}[0-9]{1,3}' docs templates README.md
```

The second and third commands should return only approved examples (`127.0.0.1` for loopback) or nothing. Placeholders in templates are expected; placeholders in prose docs or live config are drift. Check that every layer repo named in a doc still owns that piece.

### 7. Secret scan

The audit scans all text files in the repo for private key blocks, SSH public keys, common token prefixes, and literal values assigned to secret-like keys. Also run a manual pass before any public push:

```sh
bash scripts/audit.sh
git grep -nE 'password|secret|token|api[_-]?key|-----BEGIN|ssh-(rsa|ed25519)' -- ':!verification/artifacts/*.png'
```

A hit on a word in prose is usually fine; a hit on a value, a real path, or a key block is not. Rotate any real credential that ever reached a committed file; deleting the file is not enough.

## Running the audit

```sh
bash scripts/audit.sh
```

It prints one `PASS:` or `FAIL:` line per check and a final summary, and exits non-zero if any check failed. Exit 0 on a clean repo.

The audit checks:

1. `templates/opencode/opencode.json` is valid JSON, `templates/opencode/cli.json` has a plugins list, and the policy invariants hold (provider allowlist, `subagent` ask, `tool.use` hard denies, broad rules before specific allows).
2. `provenance.json` lists the layer repos with roles and commits and every reference resolves to a listed layer.
3. The repo is secret-free and has no personal home paths or literal private IPs.

To prove the audit fails when an invariant breaks, copy the repo to a temporary directory, mutate one file (for example change a `tool.use` deny to allow or inject a fake token), run `bash scripts/audit.sh` there, confirm exit 1 and a `FAIL:` line, then delete the copy. The repo verification skill automates this in its audit drive.

## Cadence

- After every host rollout, policy change, or layer-repo merge that touches this setup.
- Weekly as part of the verification-maintenance pass.
- Before publishing or syncing this public blueprint repo, to catch a personal path, hostname, IP, or accidental secret.
