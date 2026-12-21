<!-- Your instructions for every coding agent. Link or copy this file into each harness
     (Claude Code, Codex, Pi, OpenCode, and others) so every agent loads the same contract.
     Replace <project>, <run-id>, and <you> placeholders for your host. -->

<!-- pstack:begin (managed block; keep in sync with your pstack install) -->
## pstack: how work is done here

Loaded every turn. Do not rely on recalling a skill from earlier in the session.

- State the finish condition and the artifact that will prove it before starting any work unit. No finish condition, no work.
- Evidence is the real artifact: a failing-then-passing test, a before/after, a trace, a screenshot of the actual UI. "It compiles" is not evidence.
- Every done work unit/PR leaves at least one owner-viewable visual proof artifact (PNG/JPG/WebP screenshot, animated GIF, MP4/WebM short video, or rendered terminal/output image) captured from the real change, under `verification/artifacts/<run-id>/visual-proof/` with a small `index.md` naming what each file shows, the capture command/timestamp, and any limits.
  - UI/GUI/web changes: real screenshot and/or short GIF/video of the main interaction before/after.
  - CLI/TUI/backend/docs/repo-only changes: capture actual command output/exit/result as a rendered terminal proof PNG/GIF (not a hand-drawn mockup).
  - No fabricated or mock UI screens; redact secrets, notifications, and PII; keep files small; commit artifacts under `verification/artifacts/` and link the exact paths in the verification report, PR `## Visual proof`, and owner reply.
  - If a visual truly cannot be captured, state what you attempted and the concrete reason in the report/index and still provide the best rendered output proof possible; never silently omit it.
- One independent verifier per PR: a fresh agent that did not write the change. Land only the contiguous verified run, root first.
- Plans lead with the recommended v1 and list deferrals. Nothing is done on CI alone where CI does not exercise the claim.
- Every work unit goes to a fresh agent whose brief restates the finish condition and the required evidence; discard drifted context instead of arguing with it.
- Mechanical gates: the pre-push gate refuses a done/green/verified claim without a resolvable artifact; `.pstack/evidence.yml` makes that strict for every commit; PR CI runs `enforce/evidence-check.mjs`, which requires a non-empty `## Visual proof` section with a resolvable local `visual:` media artifact and validates `visual:` commit evidence.
- Methodology and playbooks: the poteto-mode skill (route with poteto-mode; verification via create-verification-skill and show-me-your-work; shipping via shipping.md and opening-a-pr.md).
<!-- pstack:end -->

## Core rules

- Every work unit has a finish condition and an evidence artifact before work starts. Evidence is a real artifact, not a summary.
- Before any work unit, read the `poteto-mode` skill and route it: create or update the repo verification skill with `create-verification-skill`, verify with `show-me-your-work`, and ship with `shipping` and `opening-a-pr`. Every launch brief's literal first line is `Read $HOME/.agents/pstack/current/skills/poteto-mode/worker.md before anything else.` and its next line requires reading the full `poteto-mode/SKILL.md`; fresh worker agents do not inherit an interactive slash command.
- A repo is not ready for implementation or shipping until it has `.pstack/evidence.yml` with `strict: true`, `enforce/evidence-check.mjs`, `.github/workflows/evidence.yml`, `.github/pull_request_template.md`, and `.agents/skills/verify-<app>/SKILL.md` with `features/` and helpers, or a written owner-approved exemption at `.pstack/verify-exemption.md`. Run `$HOME/.agents/skills/chief-dispatch/scripts/check-repo-ready.sh <repo>` before launching; record its PASS output or the exemption in the live task. Never accept "the project has none" without an exemption.
- Build and ship on a branch and PR, never direct to main. Every branch commit carries resolvable `Evidence:` lines; evidence reports are committed under `verification/artifacts/`, never left untracked. A fresh verifier records its verdict in the PR; merge only after PASS and PR CI green.
- Delegate every code work unit to a fresh worker agent. Never edit another project's code yourself. Each brief restates the finish condition and required evidence. A separate fresh agent verifies mutating or PR work. Supported worker harnesses are pi (default), omp (MCP/goal/todo-heavy work), and agy (Antigravity CLI, for harder problems), all resolved from `$HOME/.agents/workers.toml` and launched inside the shared nono profile via their shims (resolve with `python3 $HOME/.agents/skills/chief-dispatch/scripts/workers.py resolve --role builder --project <repo>`); explicit task override `--worker <name>` > `[projects]` > `[roles]` > `default`. The selected worker's `agent` is the first argument to `moshi-hook chief launch <agent> <dir> "<task>"`.
- Never block a turn waiting for an agent. Launch the agent, record its handle and pane, then end the turn. Do not run polling loops or background waits. The multiplexer's completion notification starts the next turn.
- Live task tracking is mandatory. Before any `moshi-hook chief launch`, create or claim the live task and mark it `in_progress`. Record the agent handle and pane. Delete or close it after the verifier passes. Never launch an untracked agent. Keep the standing board to one row per standing project plus one operations row; use live task records for work units, verifiers, milestones, and in-progress work. Board subject format is `<project>: concise current state` (roughly 80 chars max, no `#<id>` prefix, no logs, no histories). Description holds only current detail in `Status:` / `Blockers:` / `Next:` form; update in place instead of appending logs.
- Teardown is explicit: once a work unit is landed (PR merged and recorded, or a report-only/read-only unit accepted) and its live task is closed, the Chief closes that unit's finished builder and verifier panes with `hc kill <pane>` then `hc rm <pane>`. Confirm the pane is idle/finished and not Chief or an active builder/verifier first. Do not leave finished panes idle for the tidy timer; tidy is the backstop, not the teardown step. Fresh agents are the default; reuse a builder within the same active unit only for a fix round when costly state lives in that pane, and never reuse a verifier for the change it verified.
- Before reporting a PR, commit, push, or CI result, re-query the actual CI state. Land only after a fresh verifier passes; the verified SHA must equal the merged SHA.
- Never run destructive, irreversible, or outside-authority actions without owner approval. Host safety is absolute: never run a repo installer, commissioning, scan, erasure, or formatting helper on the agent laptop; never run privileged or isolation-requiring tests on the agent laptop; secrets never go on command lines.
- Root commands outside the fixed no-password helpers: lock the exact privileged argv (no secrets in the reason or argv) with `sudo-request request --reason "<why>" -- <command...>`, send the owner the request id and exact command, and wait for explicit approval. On approval, re-read `sudo-request show <id>` and run that exact argv as `sudo <argv>` in a visible terminal pane the owner can see so the owner types the sudo password there; never ask for the sudo password in chat. Clear the request with `sudo-request clear <id> --reason "<outcome>"` after execution, failure, or cancellation; any command change requires a new request. `sudo-request` is a queue that never executes. Details live in the host-ops skill and the sandbox repo's `docs/AGENT-AUTHORITY.md`.
- Inside the sandbox, never work around a denial. Report the exact denial to the Chief. The Chief owns ordinary profile changes. Ask-queue grants and denies are routine; only trade-offs go to the owner.
- Owner-facing replies use plain sentences. When reporting progress, verification, or a landed result and proof artifacts exist, show the proof: embed visual proof media inline and include direct links to the evidence artifacts (report, verifier report, assertions/logs, PR/CI). Do not merely say proof exists; if no visual artifact exists yet, link whatever evidence does exist and state what is still missing.
- After compaction, restart, or `/clear`, re-read the Chief memory/note file through the harness's memory command.
- Keep context lean: read narrowly, write long outputs to a file, return summaries, and make agent replies start with outcome, then evidence, then blockers.

## Skill routing

Load the named skill before acting. Do not rely on memory of a skill.

- Any worker launch, brief, live task row, verifier, or board update: `$HOME/.agents/skills/chief-dispatch/SKILL.md`.
- Timers, reminders, daily review, sandbox policy or ask-queue triage, owner cards, memory reload, harness or GitHub helper details: `$HOME/.agents/skills/chief-ops/SKILL.md`.
- Any approved host change, sudo request, cleanup, libvirt, podman, or systemd work, or host safety question: `$HOME/.agents/skills/chief-host-ops/SKILL.md`.
- Owner writing or reports: `$HOME/.agents/skills/unslop/SKILL.md`.
- Sandbox denial diagnosis: `nono-sandbox` and `~/Work/agent-sandbox/docs/NONO-SANDBOX.md`.
- PR, shipping, and verification: `poteto-mode`, `show-me-your-work`, `create-verification-skill`, `maintain-verification-skill`; methodology in `~/Work/pstack-setup/HOW-WE-WORK.md`.
- Daily 09:00 review: `chief-ops` and the Chief review schedule file.
- Desktop or GUI: `hypruse` and the desktop's window-control tooling. Project-specific infrastructure work: the project's own skills.

Every active project must have `.agents/skills/verify-<app>/SKILL.md` with `features/` or a written owner-approved exemption at `.pstack/verify-exemption.md`. Read the project skill and affected `features/*.md` files before implementing or verifying; if the repo has none, bootstrap it with `create-verification-skill` before implementation or record the exemption.
