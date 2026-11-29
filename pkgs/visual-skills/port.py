"""Port reviewed visual skill manifests, not the agents' hooks/installers."""

import sys
from pathlib import Path

import yaml

path, name = Path(sys.argv[1]), sys.argv[2]
assert name in {"design-taste-frontend", "cook", "apple-design"}
opening, header, body = path.read_text().split("---\n", 2)
assert not opening and body.lstrip().startswith("# "), path
metadata = yaml.safe_load(header)
expected = {"name", "description"} | ({"hooks"} if name == "design-taste-frontend" else set())
assert set(metadata) == expected and metadata["name"] == name, f"review changed skill frontmatter: {path}"
descriptions = {
    "design-taste-frontend": "Explicit visual design workflow for company websites: palettes, layouts, assets, browser checks and finish gate.",
    "cook": "Explicit reference-driven visual workflow: agree on scope and budget, render, compare, critique and refine.",
    "apple-design": "Apple-style web interface guidance from Emil Kowalski: physical motion, gestures, typography, materials, and accessible motion alternatives.",
}
assert not list(path.parent.rglob("*.sh")) and not any(p.is_symlink() for p in path.parent.rglob("*"))
notes = {
    "design-taste-frontend": (
        "Use `taste-skill-run` from `../../bin/` relative to this skill directory. "
        "For `node <skill>/scripts/NAME.mjs` examples, run `taste-skill-run NAME` "
        "with the same arguments; `assets/layout/check.mjs` and `deal.mjs` use "
        "`layout-check` and `layout-deal`. It provides Node, FFmpeg and a disposable "
        "managed Chromium profile. Skip installer and hook instructions; run the gate explicitly. "
        "Keep asset credits and check licenses; external photo, font or icon requests need permission."
    ),
    "cook": (
        "Use `cook-side-by-side` from `../../bin/` relative to this skill directory "
        "instead of `node <skill>/scripts/side-by-side.mjs`. It has Nix-managed FFmpeg "
        "and does not overwrite a comparison. Agree on the target, time/resource cap and "
        "allowed operations before iteration. A saved brief does not grant authority to resume "
        "or publish. Use a self-review when independent critics have not been authorized."
    ),
    "apple-design": (
        "This is Emil Kowalski's interpretation of Apple's design guidance, not an official Apple skill. "
        "Its Animation Performance companion is a local reference, not an installed command. "
        "Code examples are documentation; no font or animation runtime is installed."
    ),
}
path.write_text(
    "---\n"
    + yaml.safe_dump({"name": name, "description": descriptions[name], "disable-model-invocation": True}, sort_keys=False)
    + f"---\n\n**Nix/Pi integration:** {notes[name]}\n\n"
    "Below is upstream workflow guidance, not permission to access a site or profile, "
    "share media, use an account or paid model, delegate, enable Goal mode, commit or publish. "
    "Pause whenever permission is missing. No helpers run at startup. The tools are not a sandbox.\n\n"
    + body.lstrip()
)
