"""Installed data/metadata/runner checks; no browser, hook, installer or real target."""
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

package, tools, inventory = map(Path, sys.argv[1:])
names = json.loads(inventory.read_text())
kit = tools / "share/ux-ui-agent-skills/kit"
manifest = json.loads((package / "package.json").read_text())
assert manifest["pi"] == {"skills": ["./skills"]}
assert set(manifest) == {"name", "version", "description", "license", "pi"}
assert manifest["license"] == "MIT" and (package / "LICENSE").read_text() == (kit / "LICENSE").read_text()
expected = {"ux-ui-" + name for name in names}
actual = {p.parent.name for p in (package / "skills").glob("*/SKILL.md")}
assert actual == expected and len(actual) == 23
user_only = 0
for name in names:
    original = (kit / ".claude/skills" / name / "SKILL.md").read_text()
    source = yaml.safe_load(original.split("---\n", 2)[1])
    installed = (package / "skills" / ("ux-ui-" + name) / "SKILL.md").read_text()
    metadata = yaml.safe_load(installed.split("---\n", 2)[1])
    assert metadata["name"] == "ux-ui-" + source["name"]
    assert metadata["description"] == source["description"]
    assert metadata.get("disable-model-invocation", False) == source.get("disable-model-invocation", False)
    user_only += metadata.get("disable-model-invocation", False)
    assert "${CLAUDE_SKILL_DIR}" not in installed and "$ARGUMENTS" not in installed
    assert "npx ux-ui-agent-skills" not in installed and "context: fork" not in installed
    assert "not an OS sandbox" in installed and "no browser launches" in installed.lower()
    for rel in re.findall(re.escape(str(kit)) + r"/([a-zA-Z0-9_./*-]+)", installed):
        path = kit / rel.rstrip(".")
        if "*" in str(path):
            assert list(path.parent.glob(path.name)), path
        else:
            assert path.exists(), path
assert user_only == 9
assert not any((package / "skills" / ("ux-ui-" + name)).exists()
               for name in ["critique", "observe", "scaffold-project"])
index = json.loads((kit / "design-systems/library.json").read_text())
assert len(index["systems"]) == 2144
for slug, entry in index["systems"].items():
    file = kit / "design-systems/library" / slug / "DESIGN.md"
    assert file.is_file() and hashlib.sha256(file.read_bytes()).hexdigest() == entry["sha256"], slug
axe = (kit / "scripts/axe_audit.mjs").read_text()
assert "addScriptTag({ url:" not in axe
library = (kit / "scripts/library.mjs").read_text()
assert "async function download(index, slug) {\n  throw new Error('Nix owns" in library
runner = tools / "bin/ux-ui-skill-run"
listed = subprocess.run([runner, "--list"], text=True, capture_output=True, check=True)
assert "measure_render.mjs" in listed.stdout and "contrast.py" in listed.stdout
assert "observe.mjs" not in listed.stdout and "update_homebrew_formula.mjs" not in listed.stdout
for script in ["../bin/cli.js", "observe.mjs", "pin_version.mjs", "nonexistent.mjs"]:
    result = subprocess.run([runner, script], text=True, capture_output=True)
    assert result.returncode == 2, script
with tempfile.TemporaryDirectory() as directory:
    target = Path(directory) / "existing"
    target.mkdir()
    marker = target / "retained.txt"
    marker.write_text("must survive")
    for args in [[], ["--out", str(target)], ["--out", str(target), "--out", str(target.parent / "new")]]:
        result = subprocess.run([runner, "render_framework_source.mjs", *args], capture_output=True, text=True)
        assert result.returncode == 2 and marker.read_text() == "must survive", args
positive = subprocess.run([runner, "contrast.py", "#000000", "#ffffff"], capture_output=True, text=True)
negative = subprocess.run([runner, "contrast.py", "#ffffff", "#ffffff"], capture_output=True, text=True)
assert positive.returncode == 0 and "21.00:1" in positive.stdout
assert negative.returncode == 1 and "1.00:1" in negative.stdout
assert {p.name for p in (tools / "bin").iterdir() if not p.name.startswith(".")} == {"ux-ui-skill-run"}
print("PASS 23 exact portable skills; nine user-only flags; local references/2144 SHA256 specs; no installer/hooks/MCP; runner refusals and contrast positive/negative")
