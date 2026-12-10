"""Refresh reviewed channels only. No installer, project initialization or renderer is run."""
import argparse
import base64
import json
from pathlib import Path
import re
import subprocess
import urllib.request

def run(*argv):
    return subprocess.check_output(argv, text=True, timeout=300).strip()

def fetch(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent":"pi-nix-updater"}), timeout=45) as r:
        return r.read()

def prefetch(url, unpack=False, expected=None):
    args = ["nix","store","prefetch-file","--json"]
    if unpack: args.append("--unpack")
    if expected: args += ["--expected-hash",expected]
    return json.loads(run(*args,url))["hash"]

def update(name, pin):
    repo = pin["repo"]; ref = pin["ref"]
    assert re.fullmatch(r"[a-zA-Z0-9._-]+/[a-zA-Z0-9._-]+", repo)
    base = "https://github.com/"+repo
    if ref == "pinned":
        # Sculta's rename and the Charles skill/asset selection need explicit release review.
        assert name in {"sculta", "charles-skills"}
        return pin
    if ref == "HEAD":
        assert name == "humanlayer-skills"
        rev = run("git","ls-remote","--exit-code",base+".git","HEAD").split()[0]
        version = "0-unstable-"+rev[:12]
    else:
        release = json.loads(fetch("https://api.github.com/repos/"+repo+"/releases/latest"))
        ref = release["tag_name"]
        assert not release["prerelease"] and not release["draft"] and re.fullmatch(r"v\d+\.\d+\.\d+",ref)
        tag = "refs/tags/"+ref
        refs = {branch: sha for sha,branch in (line.split() for line in run("git","ls-remote","--exit-code",base+".git",tag,tag+"^{}").splitlines())}
        rev = refs.get(tag+"^{}",refs[tag]); version=ref[1:]
        if ref == pin["ref"] and rev != pin["rev"]: raise ValueError(f"{repo}: release tag moved")
    assert re.fullmatch(r"[0-9a-f]{40}",rev)
    out = dict(pin,ref=ref,rev=rev,version=version)
    if rev != pin["rev"]: out["hash"] = prefetch("https://codeload.github.com/"+repo+"/tar.gz/"+rev, unpack=True)
    if name == "raea":
        assets = {x["name"]:x for x in release["assets"]}; filename=f"raea-{version}-linux-x86_64.tar.gz"
        url=base+"/releases/download/"+ref+"/"+filename
        assert assets[filename]["browser_download_url"]==url and assets[filename+".sha256"]["browser_download_url"]==url+".sha256"
        digest=assets[filename]["digest"]
        assert re.fullmatch(r"sha256:[0-9a-f]{64}",digest)
        sha=digest.split(":")[1]; assert fetch(url+".sha256").decode().split()[0]==sha
        sri="sha256-"+base64.b64encode(bytes.fromhex(sha)).decode()
        if rev==pin["rev"] and sri!=pin["binaryHash"]: raise ValueError("RAEA release asset changed in place")
        if rev!=pin["rev"]: out["binaryHash"]=prefetch(url,expected=sri)
    return out

if __name__ == "__main__":
    parser=argparse.ArgumentParser();parser.add_argument("pins",type=Path);parser.add_argument("--check",action="store_true");args=parser.parse_args()
    old=json.loads(args.pins.read_text());new={name:update(name,pin) for name,pin in old.items()}
    if new!=old:
        if args.check: raise SystemExit("Community package updates available; pins not changed")
        tmp=args.pins.with_suffix(".json.new");tmp.write_text(json.dumps(new,indent=2,sort_keys=True)+"\n");tmp.replace(args.pins)
    print("Checked nine community package channels; Sculta and Charles stay at their reviewed pins.")
