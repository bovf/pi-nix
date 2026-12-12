# Visual skills (Taste, Cook, Apple Design)

| Registry entry | Pi command | Source |
| --- | --- | --- |
| `pkgs.piPackages.taste-skill` | `/skill:design-taste-frontend` | [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill/releases/tag/v2.5.1) (`v2.5.1`) |
| `pkgs.piPackages.cook` | `/skill:cook` | [Leonxlnx/cook](https://github.com/Leonxlnx/cook/tree/b23cac6fd9439dfddcab61b14808e7bf72549b46) |
| `pkgs.piPackages.apple-design` | `/skill:apple-design` | [emilkowalski/skills](https://github.com/emilkowalski/skills/blob/fba220cc17cf5699e925e6b7eac006c36eed0d00/skills/apple-design/SKILL.md) |

Built as `pi-taste-skill`, `pi-cook`, and `pi-apple-design` on `x86_64-linux`, `aarch64-linux`, and `aarch64-darwin`. All three are explicit-invocation skills with no extensions, hooks, MCP servers, or runtime installers. All three upstream codebases are MIT licensed; keep bundled third-party asset notices intact.

## Helpers

Taste and Cook keep their CLI wrappers inside the package `bin/` directory rather than on global `PATH`:

```sh
~/.pi/agent/nix-packages/taste-skill/bin/taste-skill-run --help
~/.pi/agent/nix-packages/cook/bin/cook-side-by-side --help
```

`taste-skill-run` scopes Node 22, FFmpeg, and Playwright Chromium with a temporary profile and rejects hook or custom-profile flags. `cook-side-by-side` uses FFmpeg on local inputs and refuses to overwrite an existing output file. Apple Design is documentation-only and includes Emil Kowalski's `animation-performance` reference under `references/` without adding a second skill command.

## Updating and checking

```sh
nix flake update emilkowalski-skills   # to update Apple Design alone
nix build --no-write-lock-file --no-link .#checks.x86_64-linux.visual-skills
```

The check loads all three skills offline through the Pi SDK, confirms explicit-only metadata and no hooks, runs synthetic Linux Chromium and FFmpeg comparison checks, and verifies Cook's no-overwrite refusal.
