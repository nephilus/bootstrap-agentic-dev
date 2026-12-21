#!/usr/bin/env python3
"""Read-only structural checks for the blueprint templates and docs."""
import json
import os
import re
import sys

root = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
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


required = [
    "README.md",
    "docs/loop.md",
    "docs/architecture.md",
    "docs/authority-model.md",
    "docs/permissions.md",
    "docs/workflow.md",
    "docs/auditing.md",
    "templates/opencode/opencode.json",
    "templates/opencode/cli.json",
    "templates/agents/AGENTS.md",
    "templates/agents/workers.toml",
    "templates/systemd/agent-hook.service",
    "templates/systemd/local-web-client.service",
    "templates/systemd/tidy.service",
    "templates/systemd/tidy.timer",
    "templates/nono/README.md",
    "scripts/audit.sh",
    "provenance.json",
]
for rel in required:
    check(os.path.isfile(os.path.join(root, rel)), f"required file exists: {rel}")

for rel in ("templates/opencode/opencode.json", "templates/opencode/cli.json", "provenance.json"):
    try:
        with open(os.path.join(root, rel), "r", encoding="utf-8") as fh:
            json.load(fh)
        check(True, f"valid JSON: {rel}")
    except Exception as exc:
        check(False, f"valid JSON: {rel} ({exc})")

try:
    with open(os.path.join(root, "templates/opencode/opencode.json"), "r", encoding="utf-8") as fh:
        cfg = json.load(fh)
except Exception:
    cfg = {}

check(all(k in cfg for k in ("providers", "permissions", "policies", "agents")), "opencode template has providers/permissions/policies/agents")
providers = cfg.get("providers", {}) if isinstance(cfg, dict) else {}
settings = providers.get("llm", {}).get("settings", {}) if isinstance(providers, dict) else {}
check(settings.get("apiKey") == "${LITELLM_API_KEY}", "opencode template uses placeholder provider API key")
if isinstance(providers, dict):
    local_settings = providers.get("local", {}).get("settings", {})
    check(local_settings.get("apiKey") == "none", "opencode template uses literal none for local provider")

workers_path = os.path.join(root, "templates/agents/workers.toml")
workers = open(workers_path, "r", encoding="utf-8").read() if os.path.isfile(workers_path) else ""
check(bool(re.search(r"^default\s*=", workers, re.M)), "workers.toml has default")
check(bool(re.search(r"^\[workers\.[A-Za-z0-9_-]+\]", workers, re.M)), "workers.toml has [workers.<name>]")
check(bool(re.search(r"^\[roles\]", workers, re.M)), "workers.toml has [roles]")
check("[projects." in workers, "workers.toml documents [projects] override shape")

agents_path = os.path.join(root, "templates/agents/AGENTS.md")
agents = open(agents_path, "r", encoding="utf-8").read() if os.path.isfile(agents_path) else ""
for label, pattern in (
    ("finish condition", r"finish condition"),
    ("visual proof", r"visual proof"),
    ("fresh workers", r"fresh worker"),
    ("branch and PR", r"branch and PR"),
    ("evidence gate", r"Evidence:"),
    ("host safety", r"Host safety"),
    ("sudo-request", r"sudo-request"),
    ("nono denial handling", r"never work around a denial"),
    ("skill routing", r"## Skill routing"),
):
    check(bool(re.search(pattern, agents, re.I)), f"AGENTS template covers {label}")

for rel in ("templates/systemd/agent-hook.service", "templates/systemd/local-web-client.service", "templates/systemd/tidy.service", "templates/systemd/tidy.timer"):
    text = open(os.path.join(root, rel), "r", encoding="utf-8").read() if os.path.isfile(os.path.join(root, rel)) else ""
    check("%h" in text, f"{rel} uses %h placeholder")
    check("/home/" not in text, f"{rel} has no literal home path")

nono_path = os.path.join(root, "templates/nono/README.md")
nono = open(nono_path, "r", encoding="utf-8").read() if os.path.isfile(nono_path) else ""
for term in ("agent-sandbox", "credgate", "ask-answer", "sudo-request"):
    check(term in nono, f"templates/nono/README.md mentions {term}")

if failures:
    print(f"FAIL: templates check found {failures} failure(s) out of {checks}")
    sys.exit(1)
print(f"PASS: templates and docs check clean ({checks} checks passed)")
sys.exit(0)
