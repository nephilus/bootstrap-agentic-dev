# Evidence gate

The copied pstack evidence gate (`enforce/evidence-check.mjs`) checks PR bodies and commit ranges.
The skill proves the gate accepts a complete fixture and rejects a PR body missing `## Visual proof`
and a strict commit with no `Evidence:` line.

## Sub-features

- `pr-accept` runs the PR checker against a fixture with Finish condition, Verification (`artifact:`
  and `command:`), Visual proof (`visual:` local PNG), Independent verifier (`verdict: pass`), and
  Deferrals, and expects `evidence OK`.
- `pr-reject-missing-visual` removes `## Visual proof` and expects exit 1 naming the missing section.
- `commit-accept-strict` commits a fixture with `Evidence: artifact: README.md` and expects
  `evidence OK` under `--strict`.
- `commit-reject-strict` commits a fixture without an `Evidence:` line and expects exit 1 with
  `strict mode requires an Evidence: line`.

## How to get to it (user POV)

- Run `node enforce/evidence-check.mjs pr --repo . --body <file>` on a PR body.
- Run `node enforce/evidence-check.mjs commits --repo . --range origin/main..HEAD --strict` on a
  branch.
- Run `VERIFY_RUN_ID=<id> bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive evidence`
  to run the fixture acceptance and rejection cases in the scratch copy.

## Driving it with verify.sh

Preconditions:

- `VERIFY_RUN_ID` is set to a fresh id and `scripts/verify.sh launch` exited 0.
- `scripts/verify.sh doctor` exited 0 and confirmed `enforce/evidence-check.mjs` is executable and
  the PR template has the mandatory sections.

- **PR acceptance.** Run
  `bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh drive evidence`. The
  `evidence-pr-accept` step exits 0 and logs `evidence OK`.
- **PR rejection.** The same drive runs `evidence-pr-reject-quiet` and expects exit 1 with the
  missing `## Visual proof` section message.
- **Commit acceptance.** The drive initializes a scratch git repo, commits a fixture with
  `Evidence: artifact: README.md -- fixture`, runs the strict commit checker, and logs `evidence OK`.
- **Commit rejection.** It commits a second fixture without an `Evidence:` line and expects exit 1
  with the strict-mode message.

## Gotchas

- `artifact:` paths resolve against the repo tree (or the commit tree for `commits` mode). A fixture
  path that exists only in a temp directory outside the repo will fail.
- `command:` checks resolve the first token on `PATH`, or the script path when it contains `/`, or a
  package script. `bash scripts/audit.sh` resolves.
- `visual:` requires a local media file with a matching magic signature; a text file renamed `.png`
  fails.
- CI-only evidence is rejected. Keep at least one `artifact:`, `command:`, or local `visual:` item.
- The scratch fixture repo has its own git config passed per commit; it never touches the host git
  config or the real repo history.
