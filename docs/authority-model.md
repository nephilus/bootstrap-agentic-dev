# Authority model

Snapshot date: 2026-12-21. This is the blueprint version of the model. The layer repo `agent-sandbox` owns the detailed implementation and host rollout notes.

## Three lanes

| Lane | Who | Sandbox | Host mutation | Work |
| --- | --- | --- | --- | --- |
| Chief | Unsandboxed TUI session on the host | None | Only approved host changes and centralised tooling installs | Plans, briefs, launches workers, triages asks, edits docs/skills/config, performs read-only host inspection, reviews and merges PRs |
| Sandboxed worker | Fresh agent on pi (default), omp, or agy, launched by the Chief and resolved from the worker registry | nono profile | None; no sudo, no secrets, no host write | Repo implementation and verification that can run inside nono |
| VM / rollout verifier | Disposable VM or explicitly scoped rollout agent, followed by a fresh read-only verifier | VM or scoped host agent | Only the approved rollout scope | Privileged tests, nested sandbox/mount/namespace checks, container runtimes, real host services, live provider calls, systemd, and anything blocked by nono |

### Chief

The Chief is the host orchestrator. It has host authority and coordination responsibility, not implementation responsibility.

- Runs as Pi 1.10.0 in `$HOME/.moshi/chief` with profile model `deepseek-flash` and thinking high; omp at `$HOME/.omp/profiles/chief` is the dormant fallback. Handoff and memory are not auto-loaded: after appointment, restart, compaction, or `/clear`, run `moshi-hook chief memory` and `moshi-hook chief tasks` and read the standing board at `$HOME/.local/state/omp-project-status/board.json`.
- Owns the worker-only watcher lifecycle: `chief-ops watch start` on the first worker dispatch and `chief-ops watch stop` after the last worker is torn down. The two watchers (`credgate ask-queue` every 30s, which runs `ask-answer.sh auto`, and `nono policy requests` every 1m) run only while workers are active, use a label-idempotent arm with a default `--for 2h` expiry fallback, and are never armed by hand with a 24h window.
- Edits docs, skills, and config; installs centralised host tooling once; dispatches workers; performs read-only host inspection; reviews and merges PRs.
- Never implements project code. Every code change goes to a fresh sandboxed worker with a brief that states the finish condition and required evidence.
- Host mutation is limited to approved changes through the sudo-request flow, centralised tooling install with owner approval, and read-only inspection.
- Backstops are hard denies in tool policy and the credential proxy, not trust in the prompt. The Chief can still make mistakes, so destructive and credential-touching actions are constrained mechanically.

### Sandboxed worker

- Runs inside nono with the shared profile. No host write, no sudo, no secrets, and no read access to denied paths.
- Supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems). All are resolved from `$HOME/.agents/workers.toml` and launched inside the shared nono profile through their shims; agy follows the same nono profile and shim pattern as pi and is selected explicitly. The shared profile grants `$HOME/.config/antigravity` (owner-approved agy OAuth/session store) and a read-only `$HOME/.gemini` for agy's startup extension scan (its contents are only already-granted subpaths plus the 0-byte `antigravity-unified-session` marker). agy stores its OAuth token in the file store `~/.gemini/antigravity-cli/antigravity-oauth-token-unified` because the keyring is unavailable in the sandbox, and the agy shim exports `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` unless set.
- Owns repo implementation and verification that can run inside nono: edit files in a worktree, run root-free tests and checks, capture evidence, commit on the branch.
- Never runs installers, never invokes `sudo`, and never works around a denial.
- When a privileged command is genuinely needed, the worker queues it with `sudo-request` and reports it to the Chief. When a capability is missing, the worker reports the exact denial and sandbox diagnostic to the Chief; the Chief owns ordinary profile changes.
- Briefs use agent-agnostic wording. Do not require a specific harness surface unless the work unit needs it.

### VM / rollout verifier lane

Checks that cannot run inside nono must not be done ad hoc by the Chief and must not be attempted by widening the worker profile. Dispatch them through one of these lanes:

1. **Disposable VM**: for experiments that need a disposable kernel, root, nested sandbox, container runtime, or privileged test harness.
2. **Dedicated rollout or verifier agent**: the Chief launches a fresh worker with explicit scope, allowed paths, and a report path for the approved host-side action. After it finishes, the Chief launches a fresh read-only rollout verifier that did not perform the rollout.

Rollout verifier report convention:

- Path: `verification/artifacts/<run-id>/verifier-report.md`, or `verifier-report-<scope>.md` when a unit has multiple scopes.
- Content: verdict (`PASS`, `PASS+NOTES`, or `FAIL`), branch and commit SHA or exact host-state hashes, commands run and exit codes, artifact and log paths, a checklist against the brief, limits and NOT VERIFIED items, and any discrepancies found.
- The verifier is read-only and does not fix the change it verifies. It never writes secrets into the report.
- A sandboxed worker that cannot run a required check records it as NOT VERIFIED with the command and reason. The Chief dispatches the VM or rollout lane. Never weaken a check or bypass nono to make it pass.

## Ask-queue triage

Out-of-grant requests from workers reach the credential proxy and, when not hard-denied, a file-backed ask queue with a ten-minute deadline. The 30s `credgate ask-queue` watcher runs `ask-answer.sh auto [--dry-run]`. It deterministically:

- grants read-only non-secret reads allowlisted from `host/agent-profile.json`'s `filesystem.read` / `read_file` lists;
- denies secret and deny paths, non-read operations, writes outside `$WORKDIR` and `/tmp`, and unknown capabilities;
- cards ambiguous reads and broad parent paths through the existing `card` path.

The Chief still has the manual commands:

1. Lists pending asks (`ask-answer.sh pending`).
2. Reads the exact request (`ask-answer.sh show <id>`).
3. Grants or denies routine capability requests (`grant <id> [reason]` or `deny <id> [reason]`).
4. Uses the owner card path (`card <id>`) only for a trade-off, product or security decision, or anything outside standing authority.

Routine grants and denies are ordinary operations. Never card the owner for a routine capability. Every decision lands in the hash-chained audit log.

## Root command sudo-request flow

The owner-approved developer experience is that the owner types the sudo password into a visible terminal pane, not into an agent prompt, approval card, chat field, or hidden PTY. The request queue and the approval are separate: `sudo-request` records the exact command and never executes it or calls `sudo`.

1. **Request**: inside or outside the sandbox, queue the exact command without elevation:
   `sudo-request request --reason "<why>" -- <argv...>`
   The tool prints `id:` and `path:` and sends a best-effort notification summary. Never put secrets in the reason, argv, or notification.
2. **Review and notify**: the Chief reads the exact request with `sudo-request show <id>` (and `pending` when needed), then notifies the owner with the request id and exact command. Any change to the command requires a new request.
3. **Open the visible pane**: the Chief opens a visible `hc` pane running the exact approved command for the owner:

   ```sh
   hc run --name sudo-request --cwd <dir> --no-notify --bg -- bash -lc 'sudo <argv>; rc=$?; echo "sudo-rc=$rc"; exit $rc'
   ```

   The pane prints `sudo-rc=<n>` and exits right after the command. Never use a detached `foot` window: it floats over the browser and is invisible in `hc`. The owner types the sudo password in that `hc` pane.
4. **Owner types the password**: the owner reviews the command, types the sudo password into the pane, and the command runs there. The password never goes through the agent prompt, chat, a structured question, an approval card, argv, environment variables, or a file.
5. **Verify read-only**: the Chief verifies the actual effect with read-only checks (file hashes and modes, `readlink`, service status, command output) and records the result in the rollout report or log.
6. **Clear**: the Chief archives the request with `sudo-request clear <id> --reason "<verified outcome>"` after success, failure, or cancellation. Do not leave stale pending requests.

The only no-password path is a small set of fixed zero-argument helpers installed with a narrow sudoers drop-in. Anything else uses the pane flow. Workers use `sudo-request` only and never invoke `sudo`.

## Secrets

Secrets never go on command lines, in request reasons, in ask files, in environment variables passed to workers, in chat, or in committed docs. The credential proxy injects credentials for approved routes. Templates use placeholder values (`"none"`, `"${PROVIDER_API_KEY}"`) and example domains. Provider keys and connector tokens stay in owner-managed stores that the sandbox denies.

## Owner approval boundaries

- Routine ask-queue grants and denies are ordinary operations.
- Owner cards are only for real decisions: trade-offs, product/security/compliance, money, or irreversible actions outside standing authority. One decision per card.
- Never run destructive, irreversible, or outside-authority actions without owner approval.
- Host safety is absolute: no repo installers, privileged or isolation-requiring tests on the agent laptop, no sudo beyond the approved procedure, no secrets on command lines.
- Inside nono, never work around a denial. Diagnose with the sandbox diagnostic tool, report the exact denial, and let the Chief own ordinary profile changes.
- Nono profile changes are ordinary Chief-owned host operations with validate, deploy, and commit steps, not something a worker requests or performs.

## Verifier independence

- Every mutating or PR work unit gets a separate fresh agent that did not write the change.
- The verifier runs the repo verification skill end to end, checks commit `Evidence:` lines and artifacts, and records `verdict: PASS|FAIL` in the PR `## Independent verifier` section.
- Green CI and bot approvals are not verdicts. Only a PASS from the fresh verifier counts, and the verified SHA must equal the merged SHA.
- The verifier is read-only except for its report-only commit under `verification/artifacts/<run-id>/verifier-report.md`; that commit contains only the report and carries resolvable `Evidence:` lines.
