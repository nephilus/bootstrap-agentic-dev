#!/usr/bin/env bash
# Audit the blueprint repo: opencode policy invariants, provenance references,
# and secret/sanitization hygiene. Exit 0 only when every check passes.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

exec python3 - "$ROOT" <<'PY'
import json
import os
import re
import sys

root = sys.argv[1]
failures = 0
checks = 0


def check(cond, message):
    global failures, checks
    checks += 1
    if cond:
        print(f"PASS: {message}")
    else:
        print(f"FAIL: {message}")
        failures += 1


def load_json(rel):
    path = os.path.join(root, rel)
    if not os.path.isfile(path):
        return None, None
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return json.load(fh), path
    except Exception as exc:
        return None, f"{rel}: invalid JSON ({exc})"


# --- (a) opencode template + policy invariants -----------------------------

cfg, cfg_info = load_json("templates/opencode/opencode.json")
check(isinstance(cfg, dict), "templates/opencode/opencode.json is valid JSON object" if isinstance(cfg, dict) else f"templates/opencode/opencode.json invalid: {cfg_info}")

cli, cli_info = load_json("templates/opencode/cli.json")
check(
    isinstance(cli, dict) and isinstance(cli.get("plugins"), list) and len(cli["plugins"]) > 0,
    "templates/opencode/cli.json is valid JSON with a plugins list"
    if isinstance(cli, dict) and isinstance(cli.get("plugins"), list) and len(cli["plugins"]) > 0
    else f"templates/opencode/cli.json invalid or missing plugins: {cli_info}",
)

if isinstance(cfg, dict):
    providers = cfg.get("providers")
    permissions = cfg.get("permissions")
    policies = cfg.get("policies")
    check(isinstance(providers, dict) and len(providers) > 0, "providers map is present and non-empty")
    check(isinstance(permissions, list) and len(permissions) > 0, "permissions list is present and non-empty")
    check(isinstance(policies, list) and len(policies) > 0, "policies list is present and non-empty")

    permissions = permissions if isinstance(permissions, list) else []
    policies = policies if isinstance(policies, list) else []
    providers = providers if isinstance(providers, dict) else {}

    def rules_for(rules, action):
        return [(i, r) for i, r in enumerate(rules) if isinstance(r, dict) and r.get("action") == action]

    def last_matching(rules, action, resource):
        hit = None
        for i, r in enumerate(rules):
            if not isinstance(r, dict):
                continue
            if r.get("action") != action:
                continue
            if r.get("resource") in ("*", resource):
                hit = (i, r)
        return hit

    # Provider allowlist: broad deny first, every declared provider allowed.
    provider_rules = rules_for(policies, "provider.use")
    broad_deny = [(i, r) for i, r in provider_rules if r.get("resource") == "*" and r.get("effect") == "deny"]
    provider_allows = [(i, r) for i, r in provider_rules if r.get("resource") != "*" and r.get("effect") == "allow"]
    allow_names = {r.get("resource") for _, r in provider_allows}
    providers_ok = (
        bool(broad_deny)
        and bool(provider_allows)
        and all(i > broad_deny[0][0] for i, _ in provider_allows)
        and all(name in allow_names for name in providers)
    )
    check(
        providers_ok,
        "provider.use has broad deny before specific allows covering every declared provider"
        if providers_ok
        else "provider.use allowlist missing, ordered wrong, or not covering declared providers",
    )

    # subagent must resolve to ask (last matching rule wins).
    subagent = last_matching(permissions, "subagent", "*")
    check(
        subagent is not None and isinstance(subagent[1], dict) and subagent[1].get("effect") == "ask",
        "permissions resolve subagent * to ask (last match wins)"
        if subagent is not None and subagent[1].get("effect") == "ask"
        else "permissions do not resolve subagent * to ask",
    )

    # tool.use hard denies for git push/commit/rm/sudo.
    required_denies = [
        "shell:git push *",
        "shell:git commit *",
        "shell:rm *",
        "shell:sudo *",
    ]
    missing_denies = []
    for res in required_denies:
        rule = last_matching(policies, "tool.use", res)
        if rule is None or rule[1].get("effect") != "deny":
            missing_denies.append(res)
    check(
        not missing_denies,
        "tool.use hard denies present for git push, git commit, rm, and sudo"
        if not missing_denies
        else f"tool.use hard denies missing or overridden: {', '.join(missing_denies)}",
    )

    # Broad * ask must precede specific external_directory allows.
    ext = rules_for(permissions, "external_directory")
    ext_broad_ask = [(i, r) for i, r in ext if r.get("resource") == "*" and r.get("effect") == "ask"]
    ext_allows = [(i, r) for i, r in ext if r.get("resource") != "*" and r.get("effect") == "allow"]
    order_ok = bool(ext_broad_ask) and bool(ext_allows) and ext_broad_ask[0][0] < min(i for i, _ in ext_allows)
    check(
        order_ok,
        "broad external_directory * ask precedes specific allows"
        if order_ok
        else "broad external_directory * ask missing or does not precede specific allows",
    )

    # Sensitive paths must resolve to ask after the allows.
    sensitive_dirs = [
        "$HOME/.local/state/agent-hook/*",
        "$HOME/.config/agent-hook/*",
        "$HOME/.config/gh/*",
        "$HOME/.ssh/*",
    ]
    bad_sensitive = []
    for res in sensitive_dirs:
        rule = last_matching(permissions, "external_directory", res)
        if rule is None or rule[1].get("effect") != "ask":
            bad_sensitive.append(res)
    check(
        not bad_sensitive,
        "sensitive external_directory paths resolve to ask"
        if not bad_sensitive
        else f"sensitive external_directory paths do not resolve to ask: {', '.join(bad_sensitive)}",
    )

    read_asks = ["*.env", "*.env.*", "$HOME/.ssh/*"]
    bad_read = []
    for res in read_asks:
        rule = last_matching(permissions, "read", res)
        if rule is None or rule[1].get("effect") != "ask":
            bad_read.append(res)
    check(
        not bad_read,
        "read rules ask for .env and SSH paths"
        if not bad_read
        else f"read ask missing for: {', '.join(bad_read)}",
    )

    wf = last_matching(permissions, "webfetch", "*")
    check(
        wf is not None and wf[1].get("effect") == "allow",
        "webfetch resolves to allow",
    )
    mcp_tool = [(i, r) for i, r in rules_for(permissions, "search-mcp_*") if r.get("effect") == "allow"]
    check(bool(mcp_tool), "allowed MCP tool prefix permission present")

    # Policy allowlists: broad * deny before specific allows.
    policy_ok = True
    policy_detail = []
    for action in ("mcp.use", "plugin.use", "websearch.use"):
        rule_list = rules_for(policies, action)
        broad = [(i, r) for i, r in rule_list if r.get("resource") == "*" and r.get("effect") == "deny"]
        allows = [(i, r) for i, r in rule_list if r.get("resource") != "*" and r.get("effect") == "allow"]
        good = bool(broad) and bool(allows) and broad[0][0] < min(i for i, _ in allows)
        if not good:
            policy_ok = False
            policy_detail.append(action)
    check(
        policy_ok,
        "mcp.use, plugin.use, and websearch.use allowlists have broad deny before specific allows"
        if policy_ok
        else f"policy allowlist ordering/completeness failed: {', '.join(policy_detail)}",
    )

    reviewer = cfg.get("agents", {}).get("reviewer", {}) if isinstance(cfg.get("agents"), dict) else {}
    reviewer_perms = reviewer.get("permissions", []) if isinstance(reviewer, dict) else []
    reviewer_ok = all(
        any(isinstance(r, dict) and r.get("action") == act and r.get("effect") == "deny" for r in reviewer_perms)
        for act in ("shell", "edit", "subagent")
    )
    check(reviewer_ok, "reviewer subagent denies shell, edit, and nested subagent")

# --- (b) provenance references resolve to listed layer repos ---------------

prov, prov_info = load_json("provenance.json")
if not isinstance(prov, dict):
    check(False, f"provenance.json invalid: {prov_info}")
else:
    required_layers = [
        "agent-sandbox",
        "chief-ops",
        "pstack-setup",
        "omp-project-status",
        "opencode-project-status",
        "hc-tidy",
    ]
    layers = prov.get("layers")
    layers = layers if isinstance(layers, dict) else {}
    missing_layers = [name for name in required_layers if name not in layers]
    check(not missing_layers, "provenance lists all required layer repos" if not missing_layers else f"provenance missing layers: {', '.join(missing_layers)}")

    bad_meta = []
    for name, meta in layers.items():
        if not isinstance(meta, dict):
            bad_meta.append(name)
            continue
        if not isinstance(meta.get("role"), str) or not meta["role"].strip():
            bad_meta.append(name)
        if not isinstance(meta.get("repo"), str) or not meta["repo"].strip():
            bad_meta.append(name)
        if not isinstance(meta.get("commit"), str) or not re.match(r"^[0-9a-f]{7,40}$", meta["commit"]):
            bad_meta.append(name)
    check(not bad_meta, "every provenance layer has repo, role, and hex commit SHA" if not bad_meta else f"provenance layers missing metadata: {', '.join(sorted(set(bad_meta)))}")

    check(isinstance(prov.get("generated_at"), str) and prov["generated_at"].strip(), "provenance has generated_at")
    src = prov.get("sources")
    check(isinstance(src, str) and "blueprint" in src.lower(), "provenance sources note says this repo is the blueprint, not the layer repos")

    refs = prov.get("references")
    bad_refs = []
    if not isinstance(refs, dict) or not refs:
        bad_refs.append("references map missing or empty")
    else:
        referenced_layers = set()
        for rel_path, names in refs.items():
            if not os.path.isfile(os.path.join(root, rel_path)):
                bad_refs.append(f"{rel_path} does not exist")
            if not isinstance(names, list) or not names:
                bad_refs.append(f"{rel_path} has no layer names")
                continue
            for name in names:
                if name not in layers:
                    bad_refs.append(f"{rel_path} references unknown layer {name}")
                else:
                    referenced_layers.add(name)
        unreferenced = [name for name in required_layers if name not in referenced_layers]
        if unreferenced:
            bad_refs.append(f"unreferenced layers: {', '.join(unreferenced)}")
    check(not bad_refs, "provenance references resolve to existing files and listed layer repos" if not bad_refs else f"provenance reference failures: {'; '.join(bad_refs)}")

# --- (c) secret-free and sanitized repo ------------------------------------

PRIVATE_KEY = re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----")
SSH_PUBLIC = re.compile(r"\bssh-(?:rsa|ed25519|dss|ecdsa-[a-z0-9-]+)\s+AAAA[A-Za-z0-9+/=]{20,}")
TOKEN_PREFIX = re.compile(
    r"\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-[A-Za-z0-9_-]{20,}|"
    r"xox[abprs]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35})\b"
)
SECRET_ASSIGN = re.compile(
    r"(?i)\b(api[_-]?key|access[_-]?token|auth[_-]?token|secret[_-]?key|client[_-]?secret|password|passwd)"
    r"\b\s*[:=]\s*[\"']?([A-Za-z0-9_./+=-]{8,})"
)
PERSONAL_PATH = re.compile(r"/home/(?!<you>|\$HOME)[A-Za-z0-9._-]+/")
PRIVATE_IP = re.compile(
    r"\b(?:10\.\d{1,3}\.\d{1,3}\.\d{1,3}|192\.168\.\d{1,3}\.\d{1,3}|"
    r"172\.(?:1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3})\b"
)
SKIP_EXTS = {".png", ".jpg", ".jpeg", ".gif", ".webp", ".mp4", ".webm", ".ico"}
PLACEHOLDER_PREFIXES = ("${", "<", "$")
PLACEHOLDER_WORDS = {"none", "example", "placeholder", "redacted", "changeme"}

secret_hits = []
sanitize_hits = []
scanned = 0
for dirpath, dirnames, filenames in os.walk(root):
    dirnames[:] = [d for d in dirnames if d != ".git"]
    for fname in filenames:
        if fname == ".git":
            continue
        full = os.path.join(dirpath, fname)
        rel = os.path.relpath(full, root)
        if os.path.splitext(fname)[1].lower() in SKIP_EXTS:
            continue
        try:
            with open(full, "rb") as fh:
                data = fh.read()
        except Exception:
            continue
        if b"\x00" in data[:8192]:
            continue
        text = data.decode("utf-8", errors="ignore")
        scanned += 1
        for lineno, line in enumerate(text.splitlines(), 1):
            if PRIVATE_KEY.search(line):
                secret_hits.append(f"{rel}:{lineno} (private key block)")
            if SSH_PUBLIC.search(line):
                secret_hits.append(f"{rel}:{lineno} (ssh public key)")
            if TOKEN_PREFIX.search(line):
                secret_hits.append(f"{rel}:{lineno} (token prefix)")
            for m in SECRET_ASSIGN.finditer(line):
                val = m.group(2)
                if val.lower() in PLACEHOLDER_WORDS or val.startswith(PLACEHOLDER_PREFIXES):
                    continue
                secret_hits.append(f"{rel}:{lineno} (secret-like assignment to {m.group(1)})")
            if PERSONAL_PATH.search(line):
                sanitize_hits.append(f"{rel}:{lineno} (personal home path)")
            if PRIVATE_IP.search(line):
                sanitize_hits.append(f"{rel}:{lineno} (private IP)")

check(not secret_hits, f"repo is secret-free ({scanned} text files scanned)" if not secret_hits else f"secret-like findings: {'; '.join(secret_hits[:10])}")
check(not sanitize_hits, f"repo is sanitized: no personal home paths or private IPs ({scanned} text files scanned)" if not sanitize_hits else f"sanitization findings: {'; '.join(sanitize_hits[:10])}")

# --- summary ----------------------------------------------------------------

if failures:
    print(f"FAIL: audit found {failures} failing check(s) out of {checks}")
    sys.exit(1)
print(f"PASS: audit clean ({checks} checks passed)")
sys.exit(0)
PY
