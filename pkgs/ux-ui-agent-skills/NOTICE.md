# UX/UI Agent Skills — Nix/Pi distribution

Upstream: https://github.com/plugin87/ux-ui-agent-skills
MIT copyright 2026 Thientan Soparat; the complete upstream LICENSE is retained.
Source/version/hash and the reviewed inventory are recorded beside this notice
in the owning Nix recipe's pin.json and skills.json.

Only 23 portable skills are registered with Pi, named ux-ui-<upstream-name>.
User-only invocation flags remain user-only. Claude-only critique, observe and
scaffold-project are not registered; original source files may exist in the
immutable reference kit for provenance and upstream self-tests. No Claude/Pi
hooks, global instruction files, agent profiles or MCP servers are installed.

The Nix adaptation resolves resource paths, uses a scoped managed Node/Python
runner, local integrity-checked design-system specs and axe, and the locked
nixpkgs Playwright/Chromium backend rather than upstream's Google Chrome channel.
No runtime npm/pip/browser/spec installation or CDN fallback is provided.
Dependency/browser code retains its own licenses in the Nix closure and bundled
node_modules. This is not an upstream Chrome-baseline or 52/52 certification.

The full accuracy report is a kit self-check in a disposable copy/private HOME,
not evidence about the user's project or proof of host hooks. Project checks
need explicit project targets. Scripts have the invoking user's permissions;
this package is not a sandbox. Installation/skill discovery grants no target,
account/Figma, network, capture, image-sharing, model, delegation, commit or
publication authority. No browser is launched merely by loading the skills.
