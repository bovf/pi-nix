# pi-nix

Nix flake packaging `pi-coding-agent` (1.10.0), Pi extensions and skill bundles, local MCP wrappers, and the REA reverse-engineering bundle.

This flake contains package and check definitions only. Home Manager policy lives in `badwater-ai`, and per-host selections live in `pl-badwater`.

## Core package

`packages.<system>.pi-coding-agent` builds from the official `earendil-works/pi` flake recipe pinned to stable tag `v1.10.0` (`23b38e60d350`), following this flake's `nixpkgs`. The coding-agent root lives at `lib/pi/node_modules/@earendil-works/pi-coding-agent`, with shared peer modules hoisted in `lib/pi/node_modules`.

A guarded build bridge in `overlays/pi-coding-agent/default.nix` hydrates `packages/ai/src/providers/data` from SHA-512-verified `@earendil-works/pi-ai@1.10.0` when upstream's pinned `nix/model-catalog.json` still points at the pre-release snapshot, ensuring `gpt-6.3-astra` is present offline. That guard automatically skips once upstream pins a newer catalog hash.

The core package also exports reviewed subscription context metadata as `pi-coding-agent.openaiCodexContextWindows` for `badwater-ai`'s opt-in `openai.maxContext` setting. See [docs/openai-context.md](docs/openai-context.md).

## Package registry (`pkgs.piPackages`)

`overlays.default` adds individual derivations plus the `pkgs.piPackages` descriptor map (`{ name, package }`) consumed by `badwater-ai`.

| Area | Entries in `pkgs.piPackages` |
| --- | --- |
| UI and review | `pi-open-tui`, `hunk-review`, `pi-archimedes` (opt-in alternative) |
| Development | `pi-lsp`, `pi-chrome-devtools` |
| Session and RPIV | `pi-subagents`, `remote-pi`, `pi-wait-what`, `pi-btw`, `pi-goal`, `rpiv-todo`, `rpiv-ask-user-question`, `rpiv-btw`, `rpiv-skill-changelog`, `rpiv-skill-create-handoff` |
| Workflow and guardrails | `ponytail`, `i-have-adhd`, `unslop-anything`, `anti-slop`, `humanlayer-skills`, `spec-kit` |
| Design and visual | `apple-design`, `taste-skill`, `cook`, `ux-ui-agent-skills` (Linux) |
| Creative and domain | `pixelcore` (`x86_64-linux`), `charles-skills` (local-only, 26 skills), `raea` (`x86_64-linux`, local-only), `sculta` (`x86_64-linux`) |
| Local tools and MCP | `badwater-gitlab`, `badwater-screenshot` (Linux) |

Additional standalone packages outside `pkgs.piPackages`:
- `pi-vim`: modal editor extension enabled via `badwater.ai.pi.vim.modal.enable`.
- `pi-search` and `pi-search-mcp`: local DuckDuckGo CLI and MCP server.
- `badwater-craft-mcp` (Linux): sandboxed stdio launcher for headless Storytold Craft CLIs (`figcraft`, `photocraft`, `wordcraft`, `lightcraft`, and siblings).
- `rea` (`x86_64-linux`): standalone Reverse Engineer Anything 7.1.0 CLI, skill, and stdio MCP bundle with pinned Ghidra 12.2 / JDK 25 and Rizin.

Packages with companion executables expose `cliPackage` and `piHomePackages` so Home Manager installs only the CLI binary on `PATH` instead of exposing manifest directories.

## Focused guides

- [docs/openai-context.md](docs/openai-context.md): reviewed 1.05M context metadata and offline regression check.
- [docs/rea.md](docs/rea.md): REA 7.1.0 package layout, Ghidra 12.2 / JDK 25 scope, and safety boundaries.
- [docs/gitlab.md](docs/gitlab.md): managed `glab` CLI and explicit-only GitLab skill.
- [docs/screenshot.md](docs/screenshot.md): Linux headless/GUI screenshot MCP and privacy guardrails.
- [docs/ux-ui-agent-skills.md](docs/ux-ui-agent-skills.md): 23 ported UX/UI skills and managed Nix Chromium runner.
- [docs/visual-skills.md](docs/visual-skills.md): Taste Skill, Cook, and Emil Kowalski's Apple Design skill.

## Consumer setup

```nix
{
  inputs.pi-nix = {
    url = "github:bovf/pi-nix/main";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Add `inputs.pi-nix.overlays.default` to your nixpkgs overlays, then enable packages in `badwater-ai` through `badwater.ai.pi.categories.*` or `badwater.ai.pi.packages`.

## Updating and checking

Run from the repository root with bounded parallelism:

```bash
export NIX_CONFIG="${NIX_CONFIG-}"$'\nmax-jobs = 2\ncores = 4'
nix run .#fmt -- --check
nix flake check --no-write-lock-file --builders '' -L
nix flake check --no-write-lock-file --all-systems --no-build
```

For a Pi core-only update, advance the stable tag in `pi-upstream.url` inside `flake.nix`, run `nix flake update pi-upstream`, and rebuild.

To refresh all managed pins and npm lockfiles together (requires `x86_64-linux` so REA's full bundle builds), run:

```bash
nix run .#update
```

The updater resolves latest stable releases for Pi, Hunk (and its transitive inputs), extensions, RPIV, community skills, visual skills, UX/UI skills, and REA, regenerates managed npm lockfiles with lifecycle scripts disabled, and builds the native outputs under a temporary GC-root directory. Use this workflow rather than `pi install`, `pi update`, or global npm.

## Mirrors

Private GitLab (`git@gitlab.dobryops.com:nix/pi-nix.git`) is canonical. Protected `main` pushes mirror source only to `https://github.com/bovf/pi-nix` and `https://codeberg.org/bovfbovf/pi-nix` via `.gitlab-ci.yml`. CI does not build packages or upload binaries.
