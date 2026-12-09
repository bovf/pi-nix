"""Export only reviewed skill entry points; do not activate upstream installers or agents."""
import json
import sys
from pathlib import Path
import yaml

root, package, *names = sys.argv[1:]
root = Path(root)
assert not any(p.is_symlink() for p in (root / "skills").rglob("*")), "review upstream skill symlinks before exposing them"
entries = sorted((root / "skills").glob("*/SKILL.md"))
assert sorted(names) == [p.parent.name for p in entries], (package, names)
notes = {
    "unslop-anything": "Use ../../bin/unslop-detect or ../../bin/unslop-record relative to this skill; no post-edit hook is installed.",
    "anti-slop": "For antislop-pixel helpers, use ../../bin/antislop-pixel-NAME relative to this skill. No Contrast MCP, hooks or external installer is configured.",
    "humanlayer-skills": "Use /skill:NAME in Pi. Claude commands/agents and reference workflows are examples, not installed agents. Subagents, writes to project instructions or CI, PR creation and publishing need separate scope.",
    "pixelcore": "Use the installed pixelcore NAME command instead of node scripts/NAME.mjs. Specify a project and output path; the local Chromium uses a fresh profile.",
    "raea": "Use the installed raea CLI. Offline mode is set. Do not install hooks, start services, enroll accounts, open recordings, share frames, or download models without separate approval.",
    "sculta": "Use the installed sculta CLI (Option B below), not npx, the optional MCP integration, or a server. Select an explicit input and output directory.",
}
for p in entries:
    text = p.read_text()
    first, header, body = text.split("---\n", 2)
    assert not first.strip(), p
    meta = yaml.safe_load(header)
    assert meta["name"] == p.parent.name and isinstance(meta["description"], str), p
    known = {"name", "description", "disable-model-invocation", "allowed-tools", "argument-hint", "metadata", "license", "version"}
    assert not (meta.keys() - known), f"review new upstream frontmatter in {p}"
    # Keep an explicit manifest: nested example SKILL.md and Claude-only assets do not become Pi commands.
    if package in notes:
        meta = {"name": meta["name"], "description": meta["description"], "disable-model-invocation": True}
        p.write_text("---\n"+yaml.safe_dump(meta, sort_keys=False, allow_unicode=True)+"---\n\n**Nix / Pi:** "+notes[package]+
                     " Installed by Nix; skip upstream install/update steps. Use only approved files, accounts and actions.\n\n"+body.lstrip())
    else:
        assert meta.get("disable-model-invocation") is True
manifest = {"name":"pi-"+package, "pi":{"skills":["./"+str(p.relative_to(root)) for p in entries]}}
if package == "i-have-adhd":
    manifest["pi"]["extensions"] = ["./extensions/i-have-adhd.ts"]
(root / "package.json").write_text(json.dumps(manifest, indent=2)+"\n")
