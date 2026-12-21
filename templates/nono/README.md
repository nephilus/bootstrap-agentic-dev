# nono sandbox profile, credgate, and ask queue

This directory is a pointer, not a copy. The canonical sandbox profile, credential
proxy, and ask-queue tooling live in the `agent-sandbox` layer repo:
<https://github.com/nephilus/agent-sandbox>.

Read these files there before changing a profile or approval rule:

- `docs/NONO-SANDBOX.md` — deployment model, profile grants and denies, approval
  window, network policy, and known limits.
- `docs/AGENT-AUTHORITY.md` — three-lane authority model, root command
  `sudo-request` flow, and verification lanes.
- `host/agent-profile.json` — the shared nono profile schema for boxed workers.
  It models filesystem `allow` / `read` / `deny` paths, network
  `allow_domain` / `deny_domain`, `approval_backends`, and `environment.allow_vars`.
- `host/pi`, `host/omp`, and their installers — worker shims that exec nono with
  the shared profile and the worker command.
- `host/credgate.policy.json` and `host/credgate.service` — the credential proxy
  policy and unit. Hard-denied paths and destructive methods stay denied before
  any asker is consulted.
- `credgate/credgate.py` — approval bridge that intercepts out-of-grant requests,
  writes an ask request, waits for an answer, and records a hash-chained audit row.
- `scripts/ask-answer.sh` — Chief triage helper for the file-backed ask queue:
  `pending`, `show <id>`, `grant <id> [reason]`, `deny <id> [reason]`, and
  `card <id>` for a trade-off that needs the owner.
- `host/sudo-request` — queues an exact privileged argv for owner review. It
  never executes the command and never calls `sudo`.

## Ask-queue flow

1. A boxed worker makes a request outside its profile grant. The sandbox
   approval backend sends it to the credential proxy over a local Unix socket.
2. `credgate` checks hard-deny paths and policy rules. Hard-denied requests are
   denied immediately and never queued.
3. Allowed requests are written to the ask queue as mode-0600 request files with
   a deadline. The default approval window is ten minutes; missing, malformed, or
   expired answers deny the request.
4. The Chief reads the request with `ask-answer.sh show <id>` and grants or
   denies routine capability requests with `ask-answer.sh grant|deny`. The Chief
   uses `ask-answer.sh card <id>` only for a trade-off that needs the owner.
5. Every decision is recorded in the hash-chained audit log. A denial hint feed
   can surface the denial reason back to the worker without exposing secrets.

## Secrets and credentials

The proxy injects credentials for approved routes so workers never hold provider
keys or connector tokens. Tooling never copies credentials into profiles, ask
request files, command lines, environment variables, or repository docs. Use
placeholder provider values (`"none"` or `"${PROVIDER_API_KEY}"`) in templates and
let the proxy or an owner-managed environment file supply the real value.
