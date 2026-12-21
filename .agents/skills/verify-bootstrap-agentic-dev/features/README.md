# bootstrap-agentic-dev verification map

This directory is the maintained source for verifying the user-facing behavior of this blueprint repo.
Read this index before driving, then use the matching feature file as the recipe.

## Baseline preconditions

- Run from the repository root with a fresh `VERIFY_RUN_ID`.
- Launch an isolated scratch copy with
  `bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch`. It creates
  `/tmp/verify-bootstrap-agentic-dev-$VERIFY_RUN_ID/` with a `repo/` copy that excludes `.git` and
  `verification/artifacts`.
- Evidence lives at `verification/artifacts/$VERIFY_RUN_ID/` and survives cleanup.
- Run `bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor` and require exit 0
  with all `PASS` lines before the first drive and after any surprising failure.
- Never drive an instance that was not launched and health-checked by this run.

## Driving conventions

- Start every recipe from the baseline launched state unless its preconditions say otherwise.
- Treat commands as literal; keep quoted values and flags unchanged.
- The harness is `bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh` with
  subcommands `launch`, `doctor`, `drive <feature|all>`, `cleanup`, and `proof`.
- Expected rejection paths exit non-zero and must show the rejecting message in their log.
- Mutating negative tests run only on the scratch copy, never on the real repo.
- Do not remove proof artifacts during cleanup.

## Proof and skip reporting

- Capture the action and the resulting state, not only the command output.
- CLI proof includes the command, stdout, stderr, and exit code.
- Side-effect proof includes reads of the mutated template or provenance in the scratch copy and the
  expected `FAIL:` lines.
- Record every step in `steps.tsv` and every assertion in `assertions.log`.
- Report an unreachable path with the attempted command and reason under `NOT VERIFIED`; never report
  a skipped path as verified.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the user-visible behavior.
It then uses exactly four H2 sections in this order.

1. `Sub-features` lists short IDs with one line for each behavior.
2. `How to get to it (user POV)` lists every user entry point.
3. `Driving it with verify.sh` starts with `Preconditions:` and uses labeled bullets that pair each
   action with an exact command and observable result.
4. `Gotchas` lists traps that can waste or invalidate a verification run.

## Features

- [Audit script](./audit-script.md) covers the clean repo audit, broken policy invariants, invalid
  JSON, broken provenance, and an injected secret-like value.
- [Templates and docs](./templates.md) covers required files, JSON validity, placeholder values,
  worker registry shape, AGENTS contract coverage, systemd placeholders, nono pointer, and README
  core technologies and self-built tooling tables.
- [Evidence gate](./evidence-gate.md) covers a passing PR body, a rejected missing-visual PR body,
  accepted strict commit evidence, and a rejected commit with no evidence line.
