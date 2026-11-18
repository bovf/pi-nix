# UX/UI Agent Skills for Pi

Package: `ux-ui-agent-skills`, upstream MIT release **3.1.1**, immutable Git
revision `d0ee2fa38edea5eba0b3d3a4a43f6b7e9ab923a6` from
[plugin87/ux-ui-agent-skills](https://github.com/plugin87/ux-ui-agent-skills).
`pkgs/ux-ui-agent-skills/pin.json` owns source/dependency hashes; `skills.json`
owns the reviewed portable inventory. Upstream LICENSE/attribution remain.

## Surface and boundaries

The Pi package exposes **23** skills named `ux-ui-<upstream-name>`. Nine keep
upstream's `disable-model-invocation: true`; fourteen remain model-discoverable.
Claude-only `critique`, `observe` and `scaffold-project` are deliberately omitted
from Pi discovery. Original Claude files remain only in the read-only reference
kit for provenance/self-tests; no hooks, global AGENTS/CLAUDE/settings, agent
profiles, extensions or MCP servers are registered. Package loading launches no
browser. The default package/core, providers, context policy and existing package
order are not replaced.

The port resolves Claude path variables to the immutable kit, prefixes sibling
skill calls, removes runtime-installer boilerplate, and supplies a distribution
note that preserves user/project authority. Unknown metadata, changed skill
inventory and changed user-only counts fail packaging instead of silently dropping
fields or enabling Claude-only semantics. A requested independent critique must
still be performed by an authorized reviewer, never invented or auto-delegated.

## Supporting kit and tools

`cliPackage` supplies only `ux-ui-skill-run` on PATH. It scopes managed Node22,
Python, four integrity-locked QA npm dependencies, the existing locked nixpkgs
Playwright/Chromium backend and fonts. Playwright is a deliberate Nix backend
adaptation, **not** an assertion of upstream Google Chrome baseline equivalence.
No Chrome profile or desktop setting changes. The complete 2,144 local specs are
checked against their index SHA256 values; library acquisition and axe CDN
fallback are disabled. No npm/pip/browser/spec installation occurs at runtime.
Maintenance/installer/hook-history commands are not exposed by the dispatcher.

```sh
ux-ui-skill-run --list
ux-ui-skill-run contrast.py '#000000' '#ffffff'
ux-ui-skill-run gate.mjs verify_states.mjs path/to/authorized-page.html
ux-ui-skill-run axe_audit.mjs path/to/authorized-page.html
ux-ui-skill-run render_framework_source.mjs --out ./new-render-output
```

The renderer compiles in a disposable kit copy and requires a **new** output
directory: it refuses an existing path instead of letting upstream recursively
remove it. Its input defaults to the immutable examples, or an explicit authorized
`--root`. The full `accuracy_report.mjs` runs in a disposable copy/private HOME
and labels itself a **kit self-check**, not a verdict on the user's project or
proof of installed Claude hooks. Its original gates remain intact; installation
does not inherit a 52/52 verdict. Run named gates against actual project targets.
Receipts do not use inherited Claude plugin state.

Scripts run with the caller's permissions, not an OS sandbox. Skill presence
is not target, network, Figma/account, capture, model/image-sharing, delegation,
commit/tag or publication approval. Use synthetic/headless evidence first and
respect separately approved GUI/data-sharing boundaries. No real target or
account is touched during package/discovery tests.

## Ownership, checks and update

`piPackages.ux-ui-agent-skills` and Linux package/check outputs expose the same
manifest root. `badwater-ai` alone owns default-off opt-in and stable package
links; consumers choose Heavy/Spy. Linux x86-64 native tests pass; aarch64-linux
evaluates only. The complete managed gate runtime is not advertised on Darwin.

The installed package checks 23 names/paths, nine user-only flags, all local
spec hashes, no extension/MCP/installer manifest fields, dispatcher refusals,
non-destructive renderer arguments and positive/negative contrast. Actual Pi
loader checks require zero diagnostics/hooks; private filesystem/network fixtures
exercise named render/state/axe checks, invalid contrast, SSR output and failures
for missing browser/spec resources. These do not certify all 52 upstream gates,
real Figma, subjective taste, every framework or real user applications.

The existing full updater resolves the latest stable GitHub tag to its exact
commit, verifies package version, prefetches its source and regenerates the shared
normalized runtime lock with lifecycle scripts disabled. Existing hash resolution
also handles the JSON pin. Offline updater regressions cover filtering and JSON
hash-field preservation. Do not run the full updater merely to test this package;
review any changed source/skill metadata/gates before accepting a later release.

Publication remains on private `chore/update-ai-tooling-2026-11-18` until the
operator's final approval; no main/mirror publication or activation is implied.
