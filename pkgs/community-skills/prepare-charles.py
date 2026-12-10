"""Install reviewed skill resources. Never execute upstream scripts in the build."""
import json
import shutil
import sys
from pathlib import Path

import yaml

source, selections, output = map(Path, sys.argv[1:])
skills = source / "skills"
paths = json.loads(selections.read_text())
assert len(paths) == len(set(paths))
assert sorted(paths + ["qol/charles-storage-cleanup"]) == sorted(
    entry.parent.relative_to(skills).as_posix() for entry in skills.glob("*/*/SKILL.md")
)
assert not any(p.is_symlink() for p in skills.rglob("*"))

def skip(directory, names):
    omitted = {"evals", "node_modules", ".claude", ".agents", ".mcp.json", "install-canvas-ui.sh"}
    if Path(directory).relative_to(skills).as_posix() == "editing/charles-3d-explainers/kit/models":
        omitted.update(n for n in names if n.endswith(".glb"))
    return omitted.intersection(names)

output.mkdir()
shutil.copyfile(source / "LICENSE", output / "LICENSE")
shutil.copyfile(source / "README.md", output / "UPSTREAM.md")
entries = []
for selected in paths:
    dest = output / "skills" / selected
    shutil.copytree(skills / selected, dest, ignore=skip)
    entry = dest / "SKILL.md"
    first, header, body = entry.read_text().split("---\n", 2)
    assert not first.strip(), entry
    meta = yaml.safe_load(header)
    assert meta["name"] == dest.name and isinstance(meta["description"], str), entry
    assert set(meta) <= {"name", "description", "compatibility", "effort", "license"}, entry
    portable = {k: meta[k] for k in ("name", "description", "license") if k in meta}
    portable["disable-model-invocation"] = True
    note = (
        "This is a read-only Nix resource. Use a fresh writable project copy for templates and output. "
        "Do not run upstream installers/updaters or install dependencies in the store. "
        "Provider calls, package/model downloads, GUI capture, sending data and publishing require separate approval."
    )
    if dest.name == "charles-app-audit":
        note += " Use its defensive checklist on approved local source only, not live service probes or secret values."
    if dest.name == "charles-hero-effects":
        note += " The Canvas UI installer is not included; use the bundled local options."
    if dest.name == "charles-3d-explainers":
        note += " The generated GLBs are omitted. Use procedural props or independently licensed inputs."
    if "compatibility" in meta:
        note += "\n\nUpstream requirements for optional workflows (not installed by this package): " + meta["compatibility"]
    entry.chmod(0o644)
    entry.write_text("---\n" + yaml.safe_dump(portable, sort_keys=False, allow_unicode=True) + "---\n\n"
                     + "**Nix / Pi:** " + note + "\n\n" + body.lstrip())
    entries.append("./" + entry.relative_to(output).as_posix())

(output / "package.json").write_text(json.dumps({"name": "pi-charles-skills", "pi": {"skills": entries}}, indent=2) + "\n")
(output / "nix-support").mkdir()
(output / "nix-support/badwater-local-only").touch()
