#!/usr/bin/env bash
# Isolated verification harness for bootstrap-agentic-dev.
# Mutating negative tests run against a scratch copy; the repo evidence dir is
# the only path written under the repo.
set -euo pipefail

SKILL_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
REPO_ROOT=$(cd "$SKILL_DIR/../../.." && pwd)

usage() {
  cat <<'EOF'
usage: VERIFY_RUN_ID=<id> bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh <command>

commands:
  launch
  doctor
  drive audit
  drive templates
  drive evidence
  drive all
  cleanup
  proof
EOF
}

need_run_id() {
  if [ -z "${VERIFY_RUN_ID:-}" ]; then
    echo "FAIL: set VERIFY_RUN_ID (for example: export VERIFY_RUN_ID=20261221-bootstrap-agentic-dev)" >&2
    exit 2
  fi
  if ! [[ "$VERIFY_RUN_ID" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "FAIL: VERIFY_RUN_ID must contain only letters, digits, dot, underscore, or hyphen" >&2
    exit 2
  fi
  RUN_ID=$VERIFY_RUN_ID
  BASE_ROOT=${VERIFY_BASE:-${TMPDIR:-/tmp}}
  INSTANCE_DIR="$BASE_ROOT/verify-bootstrap-agentic-dev-$RUN_ID"
  STATE_FILE="$INSTANCE_DIR/instance.env"
  SCRATCH="$INSTANCE_DIR/scratch"
  EVIDENCE_DIR="$REPO_ROOT/verification/artifacts/$RUN_ID"
}

load_state() {
  if [ ! -f "$STATE_FILE" ]; then
    echo "FAIL: no live instance for VERIFY_RUN_ID=$RUN_ID; run launch first" >&2
    exit 2
  fi
  # shellcheck disable=SC1090
  . "$STATE_FILE"
}

pass_assert() {
  printf 'PASS %s\n' "$*" >> "$EVIDENCE_DIR/assertions.log"
}

fail_assert() {
  printf 'FAIL %s\n' "$*" >> "$EVIDENCE_DIR/assertions.log"
  printf 'FAIL assertion: %s\n' "$*" >&2
}

require() {
  local message="$1"
  shift
  if "$@"; then
    pass_assert "$message"
  else
    fail_assert "$message"
    exit 1
  fi
}

run_cmd() {
  local dir="$1" name="$2" expected="$3"
  shift 3
  local log="$EVIDENCE_DIR/$name.log"
  local cmd="" arg
  for arg in "$@"; do
    if [ -z "$cmd" ]; then
      cmd=$(printf '%q' "$arg")
    else
      cmd="$cmd $(printf '%q' "$arg")"
    fi
  done
  {
    printf '$ %s\n' "$cmd"
  } > "$log"
  local rc=0
  ( cd "$dir" && "$@" ) >> "$log" 2>&1 || rc=$?
  printf '\nexit=%d (expected=%d)\n' "$rc" "$expected" >> "$log"
  printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$cmd" "$expected" "$rc" "$name.log" >> "$EVIDENCE_DIR/steps.tsv"
  if [ "$rc" -ne "$expected" ]; then
    printf 'FAIL: step %s exited %d, expected %d; see %s\n' "$name" "$rc" "$expected" "$log" >&2
    return 1
  fi
  return 0
}

assert_log() {
  local log="$1" pattern="$2" message="$3"
  if grep -Fq -- "$pattern" "$EVIDENCE_DIR/$log"; then
    pass_assert "$message"
  else
    fail_assert "$message (missing fixed text: $pattern in $log)"
    exit 1
  fi
}

assert_log_re() {
  local log="$1" pattern="$2" message="$3"
  if grep -Eq -- "$pattern" "$EVIDENCE_DIR/$log"; then
    pass_assert "$message"
  else
    fail_assert "$message (missing pattern: $pattern in $log)"
    exit 1
  fi
}

assert_no_fail_lines() {
  local log="$1" message="$2"
  if grep -q '^FAIL' "$EVIDENCE_DIR/$log"; then
    fail_assert "$message (found FAIL line in $log)"
    exit 1
  fi
  pass_assert "$message"
}

require_doctor() {
  local log="$EVIDENCE_DIR/doctor.log"
  if [ -f "$log" ] && grep -Fq 'exit=0' "$log" && ! grep -q '^FAIL' "$log"; then
    return 0
  fi
  echo "FAIL: doctor has not passed for VERIFY_RUN_ID=$RUN_ID; run doctor first" >&2
  exit 2
}

copy_repo_to_scratch() {
  local dest="$1"
  rm -rf -- "$dest"
  mkdir -p "$dest"
  cp -a "$REPO_ROOT/." "$dest/"
  rm -rf -- "$dest/.git" "$dest/verification/artifacts"
}

reset_scratch_repo() {
  copy_repo_to_scratch "$SCRATCH/repo"
}

launch() {
  if [ "$INSTANCE_DIR" = "$REPO_ROOT" ] || [[ "$INSTANCE_DIR" == "$REPO_ROOT/"* ]]; then
    echo "FAIL: refusing instance inside repo: $INSTANCE_DIR" >&2
    exit 1
  fi
  rm -rf -- "$INSTANCE_DIR" "$EVIDENCE_DIR"
  mkdir -p "$SCRATCH" "$EVIDENCE_DIR/visual-proof"
  copy_repo_to_scratch "$SCRATCH/repo"
  : > "$EVIDENCE_DIR/steps.tsv"
  : > "$EVIDENCE_DIR/assertions.log"

  cat > "$STATE_FILE" <<EOF
RUN_ID=$(printf '%q' "$RUN_ID")
INSTANCE_DIR=$(printf '%q' "$INSTANCE_DIR")
SCRATCH=$(printf '%q' "$SCRATCH")
EVIDENCE_DIR=$(printf '%q' "$EVIDENCE_DIR")
REPO_ROOT=$(printf '%q' "$REPO_ROOT")
EOF

  local log="$EVIDENCE_DIR/launch.log"
  {
    printf '$ VERIFY_RUN_ID=%s bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch\n' "$RUN_ID"
    printf 'python3: '; python3 --version
    printf 'node: '; node --version
    printf 'bash: '; bash --version | head -1
    printf 'branch: '; git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || printf 'unknown\n'
    printf 'head: '; git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || printf 'none\n'
    printf 'scratch copy ready: %s\n' "$SCRATCH/repo"
    printf 'isolation: scratch copy excludes .git and verification/artifacts\n'
    printf 'exit=0 (expected=0)\n'
  } > "$log"
  printf 'launch\tVERIFY_RUN_ID=%s bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh launch\t0\t0\tlaunch.log\n' "$RUN_ID" >> "$EVIDENCE_DIR/steps.tsv"
  pass_assert "launch created scratch copy and evidence dir"
  echo "launch complete: VERIFY_RUN_ID=$RUN_ID instance=$INSTANCE_DIR evidence=$EVIDENCE_DIR"
}

doctor() {
  load_state
  local log="$EVIDENCE_DIR/doctor.log"
  : > "$log"
  local rc=0
  dpass() { printf 'PASS %s\n' "$*" | tee -a "$log"; }
  dfail() { printf 'FAIL %s\n' "$*" | tee -a "$log"; rc=1; }

  if [ -d "$SCRATCH/repo" ] && [ "$SCRATCH/repo" != "$REPO_ROOT" ]; then
    dpass "scratch repo copy exists and is separate from the repo"
  else
    dfail "scratch repo missing or unsafe: $SCRATCH/repo"
  fi
  if [ -d "$EVIDENCE_DIR" ]; then dpass "evidence dir exists"; else dfail "evidence dir missing"; fi
  if command -v python3 >/dev/null 2>&1; then dpass "python3 on PATH"; else dfail "python3 missing"; fi
  if command -v node >/dev/null 2>&1; then dpass "node on PATH"; else dfail "node missing"; fi
  if node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 18 ? 0 : 1)' 2>/dev/null; then
    dpass "node version >= 18"
  else
    dfail "node version < 18 or not runnable"
  fi
  if command -v git >/dev/null 2>&1; then dpass "git on PATH"; else dfail "git missing"; fi

  if [ -x "$REPO_ROOT/scripts/audit.sh" ]; then dpass "scripts/audit.sh executable"; else dfail "scripts/audit.sh missing or not executable"; fi
  if [ -x "$REPO_ROOT/enforce/evidence-check.mjs" ]; then dpass "enforce/evidence-check.mjs executable"; else dfail "enforce/evidence-check.mjs missing or not executable"; fi
  if [ -f "$REPO_ROOT/.pstack/evidence.yml" ] && grep -Eq '^[[:space:]]*strict:[[:space:]]*true([[:space:]]|$)' "$REPO_ROOT/.pstack/evidence.yml"; then
    dpass ".pstack/evidence.yml strict: true"
  else
    dfail ".pstack/evidence.yml missing strict: true"
  fi
  if [ -f "$REPO_ROOT/.github/workflows/evidence.yml" ] && grep -q 'evidence-check.mjs' "$REPO_ROOT/.github/workflows/evidence.yml"; then
    dpass "evidence workflow runs evidence-check.mjs"
  else
    dfail "evidence workflow missing or does not run evidence-check.mjs"
  fi
  local tpl="$REPO_ROOT/.github/pull_request_template.md"
  if [ -f "$tpl" ] && grep -Eq '^##[[:space:]]+Finish condition' "$tpl" && grep -Eq '^##[[:space:]]+(Verification|Evidence)' "$tpl" && grep -Eq '^##[[:space:]]+Visual proof' "$tpl" && grep -Eq '^##[[:space:]]+Independent verifier' "$tpl" && grep -Eq '^##[[:space:]]+Deferrals' "$tpl"; then
    dpass "PR template has mandatory pstack sections"
  else
    dfail "PR template missing mandatory pstack sections"
  fi
  local skill="$SKILL_DIR/SKILL.md"
  for section in Launch Doctor Drive Evidence Cleanup Helpers; do
    if grep -Eiq "^#{1,3}[[:space:]]+.*${section}" "$skill"; then dpass "SKILL.md has $section section"; else dfail "SKILL.md missing $section section"; fi
  done
  if [ -f "$SKILL_DIR/features/README.md" ] && find "$SKILL_DIR/features" -maxdepth 1 -type f -name '*.md' ! -name 'README.md' | grep -q .; then
    dpass "feature map index and at least one feature file present"
  else
    dfail "feature map incomplete"
  fi
  if find "$SKILL_DIR/scripts" -maxdepth 1 -type f | grep -q .; then
    dpass "verification helper scripts present"
  else
    dfail "verification helper scripts missing"
  fi

  if python3 "$SKILL_DIR/scripts/check-templates.py" "$REPO_ROOT" >> "$log" 2>&1; then
    dpass "template and doc structure checks pass"
  else
    dfail "template and doc structure checks failed (see doctor.log)"
  fi

  printf 'exit=%d\n' "$rc" >> "$log"
  printf 'doctor\tVERIFY_RUN_ID=%s bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh doctor\t0\t%s\tdoctor.log\n' "$RUN_ID" "$rc" >> "$EVIDENCE_DIR/steps.tsv"
  return "$rc"
}

drive_audit() {
  load_state
  require_doctor

  run_cmd "$REPO_ROOT" audit-pass 0 bash scripts/audit.sh
  assert_log audit-pass.log "PASS: audit clean" "repo audit exits 0 with PASS summary"
  assert_no_fail_lines audit-pass.log "repo audit has no FAIL lines"

  # Negative 1: break the subagent ask invariant.
  reset_scratch_repo
  python3 - "$SCRATCH/repo/templates/opencode/opencode.json" <<'PY'
import json, sys
p = sys.argv[1]
with open(p, "r", encoding="utf-8") as fh:
    cfg = json.load(fh)
for rule in cfg["permissions"]:
    if rule.get("action") == "subagent":
        rule["effect"] = "allow"
with open(p, "w", encoding="utf-8") as fh:
    json.dump(cfg, fh, indent=2)
PY
  run_cmd "$SCRATCH/repo" audit-fail-invariant 1 bash scripts/audit.sh
  assert_log audit-fail-invariant.log "FAIL: permissions do not resolve subagent * to ask" "audit fails when subagent ask invariant breaks"

  # Negative 2: move the broad external_directory ask after the specific allows.
  reset_scratch_repo
  python3 - "$SCRATCH/repo/templates/opencode/opencode.json" <<'PY'
import json, sys
p = sys.argv[1]
with open(p, "r", encoding="utf-8") as fh:
    cfg = json.load(fh)
perms = cfg["permissions"]
broad = [r for r in perms if r.get("action") == "external_directory" and r.get("resource") == "*" and r.get("effect") == "ask"]
rest = [r for r in perms if not (r.get("action") == "external_directory" and r.get("resource") == "*" and r.get("effect") == "ask")]
cfg["permissions"] = rest + broad
with open(p, "w", encoding="utf-8") as fh:
    json.dump(cfg, fh, indent=2)
PY
  run_cmd "$SCRATCH/repo" audit-fail-ordering 1 bash scripts/audit.sh
  assert_log audit-fail-ordering.log "broad external_directory * ask missing or does not precede specific allows" "audit fails when broad ask order invariant breaks"

  # Negative 3: invalid opencode JSON.
  reset_scratch_repo
  printf '{not-json\n' > "$SCRATCH/repo/templates/opencode/opencode.json"
  run_cmd "$SCRATCH/repo" audit-fail-json 1 bash scripts/audit.sh
  assert_log audit-fail-json.log "FAIL: templates/opencode/opencode.json invalid" "audit fails when opencode template is invalid JSON"

  # Negative 4: remove a provenance layer.
  reset_scratch_repo
  python3 - "$SCRATCH/repo/provenance.json" <<'PY'
import json, sys
p = sys.argv[1]
with open(p, "r", encoding="utf-8") as fh:
    prov = json.load(fh)
del prov["layers"]["hc-tidy"]
with open(p, "w", encoding="utf-8") as fh:
    json.dump(prov, fh, indent=2)
PY
  run_cmd "$SCRATCH/repo" audit-fail-provenance 1 bash scripts/audit.sh
  assert_log audit-fail-provenance.log "provenance missing layers: hc-tidy" "audit fails when a provenance layer is removed"

  # Negative 5: inject a secret-like assignment into a scratch copy.
  reset_scratch_repo
  printf 'apiKey: %s\n' "$(printf 'A%.0s' $(seq 1 24))" > "$SCRATCH/repo/leak.txt"
  run_cmd "$SCRATCH/repo" audit-fail-secret 1 bash scripts/audit.sh
  assert_log audit-fail-secret.log "secret-like assignment" "audit fails when a secret-like value is injected"
}

drive_templates() {
  load_state
  require_doctor
  run_cmd "$REPO_ROOT" templates 0 python3 .agents/skills/verify-bootstrap-agentic-dev/scripts/check-templates.py .
  assert_log templates.log "PASS: templates and docs check clean" "template and doc structure checks pass"
  assert_no_fail_lines templates.log "template and doc checks have no FAIL lines"
}

drive_evidence() {
  load_state
  require_doctor

  reset_scratch_repo
  mkdir -p "$SCRATCH/repo/verification/artifacts/fixture/visual-proof"
  printf '%s' 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==' | base64 -d > "$SCRATCH/repo/verification/artifacts/fixture/visual-proof/proof.png"

  cat > "$SCRATCH/pr-good.md" <<'EOF'
## Finish condition

Fixture proves a complete bootstrap PR body passes the evidence gate.

## Verification

- artifact: `README.md` — blueprint front page
- command: `bash scripts/audit.sh` — audit entrypoint resolves

## Visual proof

- visual: `verification/artifacts/fixture/visual-proof/proof.png` — tiny valid PNG fixture

## Independent verifier

- agent/session: verify-bootstrap-agentic-dev fixture
- verdict: pass — fixture

## Deferrals

none — fixture
EOF

  cat > "$SCRATCH/pr-missing-visual.md" <<'EOF'
## Finish condition

Fixture proves a missing Visual proof section is rejected.

## Verification

- artifact: `README.md` — blueprint front page

## Independent verifier

- agent/session: verify-bootstrap-agentic-dev fixture
- verdict: pass — fixture

## Deferrals

none — fixture
EOF

  run_cmd "$SCRATCH/repo" evidence-pr-accept 0 node enforce/evidence-check.mjs pr --repo . --body "$SCRATCH/pr-good.md"
  assert_log evidence-pr-accept.log "evidence OK" "PR evidence gate accepts complete fixture"
  run_cmd "$SCRATCH/repo" evidence-pr-reject-quiet 1 node enforce/evidence-check.mjs pr --repo . --body "$SCRATCH/pr-missing-visual.md"
  assert_log evidence-pr-reject-quiet.log 'missing or empty "## Visual proof" section' "PR evidence gate rejects missing Visual proof"

  run_cmd "$SCRATCH/repo" evidence-git-init 0 git -C . init -q
  run_cmd "$SCRATCH/repo" evidence-git-add 0 git -C . add -A
  run_cmd "$SCRATCH/repo" evidence-commit-base 0 git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m "chore: fixture base"
  local base_sha
  base_sha=$(git -C "$SCRATCH/repo" rev-parse HEAD)
  printf 'fixture evidence\n' > "$SCRATCH/repo/proof.txt"
  run_cmd "$SCRATCH/repo" evidence-commit-add 0 git -C . add proof.txt
  run_cmd "$SCRATCH/repo" evidence-commit-good 0 git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m "docs: fixture with evidence" -m "Evidence: artifact: README.md -- fixture"
  run_cmd "$SCRATCH/repo" evidence-commit-accept 0 node enforce/evidence-check.mjs commits --repo . --range "$base_sha..HEAD" --strict
  assert_log evidence-commit-accept.log "evidence OK" "strict commit evidence accepts resolvable artifact"
  local good_sha
  good_sha=$(git -C "$SCRATCH/repo" rev-parse HEAD)
  printf 'fixture missing evidence\n' > "$SCRATCH/repo/no-evidence.txt"
  run_cmd "$SCRATCH/repo" evidence-commit-add-bad 0 git -C . add no-evidence.txt
  run_cmd "$SCRATCH/repo" evidence-commit-bad 0 git -C . -c user.name=Verify -c user.email=verify@example.invalid commit -q -m "docs: fixture without evidence"
  run_cmd "$SCRATCH/repo" evidence-commit-reject 1 node enforce/evidence-check.mjs commits --repo . --range "$good_sha..HEAD" --strict
  assert_log evidence-commit-reject.log "strict mode requires an Evidence: line" "strict commit evidence rejects commit without Evidence line"
}

drive_all() {
  drive_audit
  drive_templates
  drive_evidence
}

cleanup() {
  load_state
  local status=0
  local log="$EVIDENCE_DIR/cleanup.log"
  {
    printf '$ VERIFY_RUN_ID=%s bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup\n' "$RUN_ID"
  } > "$log"

  if [ "$INSTANCE_DIR" = "$REPO_ROOT" ] || [[ "$INSTANCE_DIR" != "$BASE_ROOT"/verify-bootstrap-agentic-dev-* ]]; then
    echo "FAIL: refusing to remove unexpected instance path: $INSTANCE_DIR" >&2
    exit 1
  fi
  rm -rf -- "$INSTANCE_DIR"
  if [ ! -e "$INSTANCE_DIR" ]; then
    pass_assert "scratch instance removed by cleanup"
    printf 'PASS scratch instance removed: %s\n' "$INSTANCE_DIR" >> "$log"
  else
    fail_assert "scratch instance still exists after cleanup"
    printf 'FAIL scratch instance still exists: %s\n' "$INSTANCE_DIR" >> "$log"
    status=1
  fi
  if [ -d "$EVIDENCE_DIR" ] && find "$EVIDENCE_DIR" -type f | grep -q .; then
    pass_assert "evidence survived cleanup"
    printf 'PASS evidence survived cleanup: verification/artifacts/%s/\n' "$RUN_ID" >> "$log"
  else
    fail_assert "evidence missing after cleanup"
    printf 'FAIL evidence missing after cleanup\n' >> "$log"
    status=1
  fi
  {
    printf 'evidence files:\n'
    find "$EVIDENCE_DIR" -type f -printf '%P\n' | sort
    printf 'exit=%d\n' "$status"
  } >> "$log"
  printf 'cleanup\tVERIFY_RUN_ID=%s bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh cleanup\t0\t%s\tcleanup.log\n' "$RUN_ID" "$status" >> "$EVIDENCE_DIR/steps.tsv"
  return "$status"
}

proof() {
  if [ ! -d "$EVIDENCE_DIR" ] || [ ! -f "$EVIDENCE_DIR/steps.tsv" ]; then
    echo "FAIL: no evidence for VERIFY_RUN_ID=$RUN_ID at $EVIDENCE_DIR; run launch and drives first" >&2
    exit 2
  fi
  local report="$EVIDENCE_DIR/report.md"
  local log_files artifact_files
  log_files=$(find "$EVIDENCE_DIR" -maxdepth 1 -type f -name '*.log' -printf '%f\n' | sort)
  artifact_files=$(find "$EVIDENCE_DIR" -type f -printf '%P\n' | sort)
  {
    printf '# bootstrap-agentic-dev verification proof run %s\n\n' "$RUN_ID"
    printf -- '- Repo: `bootstrap-agentic-dev` (blueprint repo)\n'
    printf -- '- Skill: `.agents/skills/verify-bootstrap-agentic-dev/SKILL.md`\n'
    printf -- '- Evidence dir: `verification/artifacts/%s/`\n' "$RUN_ID"
    printf -- '- Proof command: `VERIFY_RUN_ID=%s bash .agents/skills/verify-bootstrap-agentic-dev/scripts/verify.sh proof` (exit 0)\n' "$RUN_ID"
    if [ -e "$INSTANCE_DIR" ]; then
      printf -- '- Cleanup status: scratch instance still present at `%s`\n\n' "$INSTANCE_DIR"
    else
      printf -- '- Cleanup status: scratch instance removed; evidence preserved\n\n'
    fi

    printf '## Commands and exit codes\n\n'
    printf '| Step | Exact command | Expected exit | Actual exit | Log |\n'
    printf '| --- | --- | --- | --- | --- |\n'
    awk -F'\t' '{gsub(/\|/, "\\|"); printf "| %s | `%s` | %s | %s | [%s](%s) |\n", $1, $2, $3, $4, $5, $5}' "$EVIDENCE_DIR/steps.tsv"
    printf '\n## Assertions\n\n```text\n'
    cat "$EVIDENCE_DIR/assertions.log"
    printf '```\n\n## Key output\n\n'
    local f
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      printf '### %s\n\n```text\n' "$f"
      if [ "$f" = "audit-pass.log" ] || [ "$f" = "templates.log" ] || [ "$f" = "doctor.log" ] || [ "$f" = "cleanup.log" ]; then
        cat "$EVIDENCE_DIR/$f"
      else
        grep -E '^(PASS|FAIL|evidence OK|\$|exit=)' "$EVIDENCE_DIR/$f" | head -30 || true
      fi
      printf '```\n\n'
    done <<< "$log_files"

    if [ -d "$EVIDENCE_DIR/visual-proof" ]; then
      printf '## Visual proof\n\n'
      local vf visual_files
      visual_files=$(find "$EVIDENCE_DIR/visual-proof" -maxdepth 1 -type f -printf '%f\n' | sort)
      while IFS= read -r vf; do
        [ -n "$vf" ] || continue
        case "$vf" in
          *.png|*.jpg|*.jpeg) printf -- '- ![%s](visual-proof/%s)\n' "$vf" "$vf" ;;
          *) printf -- '- [%s](visual-proof/%s)\n' "$vf" "$vf" ;;
        esac
      done <<< "$visual_files"
      printf '\n'
    fi

    printf '## Artifact paths\n\n'
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      printf -- '- `verification/artifacts/%s/%s`\n' "$RUN_ID" "$f"
    done <<< "$artifact_files"

    printf '\n## NOT VERIFIED\n\n'
    printf -- '- Layer repo internals and live host systemd/config state are out of scope for this blueprint repo. The audit validates template invariants, provenance references, and local hygiene; it does not fetch remote SHAs or prove a live deployment.\n'
    printf -- '- No privileged, bubblewrap, container, or VM checks were required or attempted; none were run.\n'
  } > "$report"
  printf 'report written: %s\n' "$report"
}

main() {
  local command="${1:-}"
  case "$command" in
    launch)
      [ "$#" -eq 1 ] || { usage >&2; exit 2; }
      need_run_id
      launch
      ;;
    doctor)
      [ "$#" -eq 1 ] || { usage >&2; exit 2; }
      need_run_id
      doctor
      ;;
    drive)
      [ "$#" -eq 2 ] || { usage >&2; exit 2; }
      need_run_id
      case "$2" in
        audit) drive_audit ;;
        templates) drive_templates ;;
        evidence) drive_evidence ;;
        all) drive_all ;;
        *) usage >&2; exit 2 ;;
      esac
      ;;
    cleanup)
      [ "$#" -eq 1 ] || { usage >&2; exit 2; }
      need_run_id
      cleanup
      ;;
    proof)
      [ "$#" -eq 1 ] || { usage >&2; exit 2; }
      need_run_id
      proof
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
}

main "$@"
