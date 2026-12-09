"""Port two single-file skills without the workspace's shell expander or agent presets."""
import json
from pathlib import Path
import re
import sys

source, output, name, node = sys.argv[1:]
out = Path(output)
dest = out / "skills" / ("rpiv-" + name)
opening, header, body = Path(source).read_text().split("---\n", 2)
assert not opening and f"name: {name}\n" in header and name in ("changelog", "create-handoff")
description = re.search(r"^description: (.+)$", header, re.M).group(1)
assert len(re.findall(r"^`{3}!", body, re.M)) == 1
body = body.replace("```!", "Run these read-only metadata commands explicitly in the approved repo:\n\n```sh")
def helper(match):
    p = dest / "helpers" / match[1]
    assert p.is_file()
    return f'"{node}" "{p}"'
body = re.sub(r'node "\$\{SKILL_DIR\}/\.\./_shared/([a-z-]+\.mjs)"', helper, body)
assert "_shared/" not in body and "```!" not in body
body = body.replace("/skill:create-handoff", "/skill:rpiv-create-handoff").replace("/skill:changelog", "/skill:rpiv-changelog")
if name == "create-handoff":
    body, hits = re.subn(r"^\*\*Next step:\*\*.*?/skill:resume-handoff.*$", "**Next step:** Give the saved handoff path to a fresh Pi session.", body, flags=re.M)
    assert hits == 1
note = ("Explicit-only Nix/Pi port. Use the user's arguments directly; no shell expansion, setup, "
        "workflow runner, agents or automatic commits. When the text calls for ask_user_question, "
        "ask in chat and wait if that optional tool isn't loaded. Only inspect the approved repository "
        "and write the requested artifact; never publish it implicitly.")
(dest / "SKILL.md").write_text(f"---\nname: rpiv-{name}\ndescription: {json.dumps(description)}\ndisable-model-invocation: true\n---\n\n{note}\n\n" + body.lstrip())
(out / "package.json").write_text(json.dumps({"name": "rpiv-skill-"+name, "pi": {"skills": [f"./skills/rpiv-{name}/SKILL.md"]}}) + "\n")
