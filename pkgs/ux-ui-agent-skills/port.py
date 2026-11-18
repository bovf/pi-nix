"""Port the reviewed Claude skill subset to Pi; never install agent configuration."""
import json
import re
import sys
from pathlib import Path

import yaml

kit, out, inventory = map(Path, sys.argv[1:4])
names = json.loads(inventory.read_text())
omitted = {"critique", "observe", "scaffold-project"}
source = kit / ".claude/skills"
assert set(p.parent.name for p in source.glob("*/SKILL.md")) == set(names) | omitted
assert len(names) == len(set(names)) == 23
runner = str(kit.parent.parent.parent / "bin/ux-ui-skill-run")
# kit = <tools>/share/ux-ui-agent-skills/kit
assert runner.endswith("/bin/ux-ui-skill-run")
root = "${CLAUDE_SKILL_DIR}/../../.."
manifest = []
for name in names:
    text = (source / name / "SKILL.md").read_text()
    assert text.startswith("---\n")
    header, body = text[4:].split("\n---\n", 1)
    metadata = yaml.safe_load(header)
    assert set(metadata) <= {"name", "description", "disable-model-invocation"}, name
    assert metadata["name"] == name and isinstance(metadata["description"], str)
    assert isinstance(metadata.get("disable-model-invocation", False), bool)
    # Replace only the repeated installer/fallback block, not design guidance.
    lines = body.splitlines(keepends=True)
    start = next(i for i, line in enumerate(lines) if line.strip() == "## Requirements")
    step = next(i for i in range(start, len(lines)) if lines[i].startswith("> **Step 0:"))
    end = step
    while end < len(lines) and (lines[end].startswith(">") or
            (not lines[end].strip() and end + 1 < len(lines) and lines[end + 1].startswith(">"))):
        end += 1
    body = "".join(lines[:start] + lines[end:]).strip()
    assert "npx ux-ui-agent-skills" not in body and "npx skills@" not in body
    body = body.replace(root, str(kit)).replace("`$ARGUMENTS`", "the user's request")
    assert "${CLAUDE_SKILL_DIR}" not in body and "$ARGUMENTS" not in body
    # Explicit commands use the scoped Nix toolchain, not ambient node/python.
    body = re.sub(r"\b(?:node|python3) " + re.escape(str(kit)) + r"/scripts/([a-z0-9_]+\.(?:mjs|py))",
                  lambda m: runner + " " + m[1], body)
    for sibling in sorted(names, key=len, reverse=True):
        body = re.sub(r"(?<![\w/:.-])/" + re.escape(sibling) + r"(?![\w-])",
                      "/skill:ux-ui-" + sibling, body)
    for unsupported in omitted:
        body = re.sub(r"(?<![\w/:.-])/" + unsupported + r"(?![\w-])",
                      f"the omitted Claude-only {unsupported} workflow (report this gap)", body)
    metadata["name"] = "ux-ui-" + name
    note = f"""## Nix / Pi distribution

This is a scoped port of the MIT UX/UI Agent Skills kit. Its immutable kit is
`{kit}`. Use `{runner} <script.mjs|script.py> [args...]` for managed Node/Python,
Playwright/Chromium and local axe. Do not run npx/npm/pip to install this kit,
download browsers/specs, or rewrite the Nix store. For outputs, choose an explicit
project-owned path. Bare script paths below are also available for reading.

Only 23 Pi skills are installed, prefixed `ux-ui-`. Upstream user-only flags stay
user-only. Claude's critique/fork, observe/hooks and scaffold-project integration
are not installed. If independent review is requested, report it as still owed;
never pretend a fork occurred or delegate without explicit operator approval.
The bundled CLAUDE/AGENTS/rule files are reference material, not global instructions.
Do not install their hooks, settings, agent files or MCP server.

The declared Nix browser is managed Chromium, not upstream's Google Chrome channel;
missing dependencies are failures, never measured passes. `accuracy_report.mjs`
is a temporary-copy **kit self-check**, not a verdict on the user's application
or proof that Claude hooks are installed. Run named gates against actual authorized
project targets and report real output/limitations; no upstream 52/52 claim is
inherited by installation. No browser launches when these skills are loaded.

Skill installation grants no target, account, Figma, network, capture, image-sharing,
model/provider, commit, tag, release or publish permission. Follow higher-priority
user/project rules; use synthetic/headless evidence first and ask before real GUI
or personal-data access/sharing. Gate tools run with the caller's permissions;
this package is not an OS sandbox.

"""
    directory = out / "skills" / metadata["name"]
    directory.mkdir(parents=True)
    (directory / "SKILL.md").write_text("---\n" + yaml.safe_dump(metadata, sort_keys=False,
        allow_unicode=True, width=10000) + "---\n\n" + note + body + "\n")
    manifest.append({"upstream": name, "name": metadata["name"],
                     "userOnly": metadata.get("disable-model-invocation", False)})
assert sum(item["userOnly"] for item in manifest) == 9
(out / "skills.json").write_text(json.dumps(manifest, indent=2) + "\n")
