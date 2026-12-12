# Badwater GitLab skill

`packages.<system>.badwater-gitlab` provides an explicit-invocation Pi skill and `bin/glab` (symlinked to the same system's pinned nixpkgs `glab`). `pkgs.piPackages.badwater-gitlab` exposes the standard descriptor.

There is no startup extension, runtime installer, or local MCP proxy. Generated `references/cli.md` records the exact installed `glab` version and path.

## Usage

```text
/skill:badwater-gitlab connect
/skill:badwater-gitlab review <approved project and issue/MR>
/skill:badwater-gitlab ci <approved project and pipeline/job>
```

Reference files under `pkgs/badwater-gitlab/references/` cover connection, CLI usage, MR review, and CI log handling. Installing the package does not grant GitLab login, read access, or write authority.

Home Manager registration of GitLab's native HTTP MCP endpoint (`https://<host>/api/v4/mcp`) lives in `badwater-ai`, where it starts disabled by default until you authenticate manually. MCP OAuth and `glab auth login` are separate credentials; never copy a CLI token into MCP config.

## Check

```sh
nix build .#checks.x86_64-linux.badwater-gitlab --no-link
```

Loads the installed package through the Pi SDK in an inert home and verifies skill discovery and `glab --version` without touching credentials or the network.
