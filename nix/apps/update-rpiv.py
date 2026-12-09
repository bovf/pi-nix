"""Bind standalone RPIV helpers to the same stable release as the npm Todo package."""
import json
from pathlib import Path
import re
import subprocess
import sys
import urllib.request

lock, target = map(Path, sys.argv[1:])
version = json.loads(lock.read_text())["version"]
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version)
repo = "https://github.com/juicesharp/rpiv-mono.git"
tag = "refs/tags/v"+version
refs = dict((ref, sha) for sha, ref in (line.split() for line in subprocess.check_output(
    ["git", "ls-remote", "--exit-code", repo, tag, tag+"^{}"], text=True, timeout=30
).splitlines()))
rev = refs.get(tag+"^{}", refs[tag])
with urllib.request.urlopen("https://registry.npmjs.org/@juicesharp%2frpiv-todo/"+version, timeout=30) as response:
    parent = json.load(response)
assert parent["version"] == version and parent["gitHead"] == rev and re.fullmatch(r"[0-9a-f]{40}", rev)
old = json.loads(target.read_text())
if old["version"] == version:
    assert old["rev"] == rev, "RPIV tag moved; review it instead of overwriting the pin"
else:
    src = json.loads(subprocess.check_output(["nix", "store", "prefetch-file", "--unpack", "--json",
        "https://codeload.github.com/juicesharp/rpiv-mono/tar.gz/"+rev], text=True, timeout=180))
    assert re.fullmatch(r"sha256-[A-Za-z0-9+/]{43}=", src["hash"])
    tmp = target.with_suffix(".json.new")
    tmp.write_text(json.dumps({"version":version,"rev":rev,"hash":src["hash"]},indent=2)+"\n")
    tmp.replace(target)
print(f"Verified RPIV npm release {version} = Git v{version} at {rev}")
