# Taste Skill and Cook for Pi

| Registry entry | Pi command | Source authority |
| --- | --- | --- |
| `pkgs.piPackages.taste-skill` | `/skill:design-taste-frontend` | [Taste Skill v2.5.1](https://github.com/Leonxlnx/taste-skill/releases/tag/v2.5.1), `f6b76575f949707b4e3c37cd86cb44b0b98643e8` |
| `pkgs.piPackages.cook` | `/skill:cook` | [Cook](https://github.com/Leonxlnx/cook/tree/b23cac6fd9439dfddcab61b14808e7bf72549b46), reviewed untagged commit `b23cac6fd9439dfddcab61b14808e7bf72549b46` |

Select these entries using the existing `badwater.ai.pi.packages` list. The
outputs are `pi-taste-skill` and `pi-cook` on x86_64 Linux, aarch64 Linux and
Apple Silicon Darwin. The immutable source inputs and NAR hashes live in
`flake.lock`. The updater resolves Taste's published stable tag and the current
untagged Cook revision; review any source and workflow change before publishing.

Both skills are explicit-only. The Pi package manifests expose only `skills`.
No upstream installer, Claude Stop hook, extension, MCP, goal activation,
profile import, tool call or delegation happens at startup. Cook's reference
comparison loop needs a user-approved scope and resource cap; having its files
installed or a saved brief does not authorize unattended work, media sharing,
network/account use, delegation or publication. The kits are not sandboxes.

## Managed helpers

The helpers are below each installed Pi package's `bin/`, not extra global PATH
entries. With Badwater's Home Manager package links, for example:

```sh
~/.pi/agent/nix-packages/taste-skill/bin/taste-skill-run --help
~/.pi/agent/nix-packages/cook/bin/cook-side-by-side --help
```

Taste retains its starter, assets, libraries, references and scripts. The runner
uses managed Node 22, FFmpeg and Playwright's full Chromium with a fresh temporary
profile; it rejects hook and supplied-profile arguments. Run gates manually; use
only authorized targets and keep any served root small (not HOME). Browser
captures, external asset downloads and project writes are user-directed; they
are not automatically authorized by installing the skill. The screenshot script
bounds its wait for idle headless compositor frames, without replacing the actual
capture. Cook retains its templates/references, and its helper uses FFmpeg with
local file/pipe inputs and atomically refuses to overwrite a comparison.

Both code licenses are MIT (Leonxlnx/Leon Lin). Keep the bundled original licenses
and the individual credits for Taste's photographs/icons and other assets; MIT
on the code is not a grant over third-party assets or marks. No TasteCode desktop
application, API account, optional companion skill or runtime installer is included.

## Verification

```sh
nix build --no-write-lock-file --no-link .#checks.x86_64-linux.visual-skills
```

The fixture runs the installed Pi loader offline, checks both explicit-only
entries and no extensions/hooks, exercises Taste's managed helper and refusal
paths, renders a synthetic page with managed Chromium on Linux, and compares
synthetic inputs via Cook with a no-overwrite negative. This is not certification
of every upstream checker, real sites/projects/media, or native non-x86 runs.
