# UX/UI Agent Skills

Packages [plugin87/ux-ui-agent-skills](https://github.com/plugin87/ux-ui-agent-skills) (MIT, release 3.1.1, commit `d0ee2fa38edea5eba0b3d3a4a43f6b7e9ab923a6`) on Linux as `packages.<linux-system>.ux-ui-agent-skills` and `pkgs.piPackages.ux-ui-agent-skills`. Pins and hashes live in `pkgs/ux-ui-agent-skills/pin.json`; the portable skill inventory lives in `skills.json`.

## What is exposed

The package exports 23 skills named `ux-ui-<name>`. Nine keep upstream's `disable-model-invocation: true` flag; 14 remain model-discoverable. Three Claude-specific workflows (`critique`, `observe`, `scaffold-project`) are excluded from Pi discovery. No Claude hooks, global instructions, extensions, or MCP servers are registered, and loading the package never launches a browser.

`cliPackage` installs only `ux-ui-skill-run` on `PATH`. It wraps Node 22, Python, four integrity-locked QA npm packages, and nixpkgs Playwright/Chromium with fonts and all 2,144 hash-checked local design specs. Network spec downloads and axe CDN fallbacks are disabled.

```sh
ux-ui-skill-run --list
ux-ui-skill-run contrast.py '#000000' '#ffffff'
ux-ui-skill-run gate.mjs verify_states.mjs path/to/page.html
ux-ui-skill-run axe_audit.mjs path/to/page.html
ux-ui-skill-run render_framework_source.mjs --out ./new-render-output
```

`render_framework_source.mjs` refuses an existing output directory so it cannot delete files. `accuracy_report.mjs` runs in a disposable copy as a kit self-check, not an audit of your project. All scripts run with your normal user permissions (no OS sandbox).

## Check

```sh
nix build .#checks.x86_64-linux.ux-ui-agent-skills --no-link
```

Verifies all 23 skill names, 9 user-only flags, local spec SHA-256 hashes, Pi SDK discovery with zero warnings, and synthetic offline Playwright/axe/contrast checks. `aarch64-linux` is evaluated only; Darwin is not advertised for the full browser runner.
