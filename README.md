# pi-nix

Nix flake for `pi-coding-agent` and maintained Pi extensions/packages.

This repo is package/build logic only. Home Manager policy lives in
[`badwater-ai`](git@gitlab.dobryops.com:nix/badwater-ai.git); host choices live
in `pl-badwater`.

## Remote

```text
git@gitlab.dobryops.com:nix/pi-nix.git
```

## Outputs

```nix
overlays.default
overlays.pi-coding-agent
overlays.pi-vim
overlays.pi-search
overlays.pi-packages
overlays.badwater-craft-mcp
overlays.badwater-gitlab
overlays.badwater-screenshot
overlays.visual-skills

packages.${system}.pi-coding-agent
packages.${system}.pi-vim
packages.${system}.pi-search
packages.${system}.pi-search-mcp
packages.${system}.hunk-review
packages.${system}.rpiv-todo
packages.${system}.pi-archimedes
packages.${system}.pi-subagents
packages.${system}.remote-pi
packages.${system}.pi-open-tui
packages.${system}.pi-agy-tether
packages.${system}.ponytail
packages.${system}.pi-wait-what
packages.${system}.pi-lsp
packages.${system}.pi-chrome-devtools
packages.${system}.pi-btw
packages.${system}.pi-goal
packages.${system}.pi-taste-skill
packages.${system}.pi-cook
packages.${system}.pi-apple-design
packages.${system}.badwater-gitlab
# Linux-only local runtimes:
packages.${system}.badwater-screenshot
packages.${system}.badwater-craft-mcp
# x86_64-linux-only complete native/static bundle:
packages.x86_64-linux.rea
```

`pi-coding-agent` uses the official `earendil-works/pi` flake's Nix recipe,
locked to Pi **1.8.0** (`867444aa64f64a5dd69efe74a620530fa5fd37ea`). The
`pi-upstream` input selects stable release tags and follows this flake's nixpkgs.
The operator approved leaving the lagging `stable` branch. The updater now resolves
Pi/Hunk stable tags before locking, rather than selecting Hunk's beta main.
Upstream owns Node 22, source/install locks, catalog hydration and install checks;
there is no second local core recipe or independently updated core hash.

A uniquely matched workspace-install hook packs the upstream build's compiled
Durable/Chord artifacts in the same host output, with an obsolescence guard.
Pi 1.5.2 now owns schema packing/install mapping, so its obsolete local bridge is
retired; the installed schema validation probe remains mandatory. Locked metadata/Nix context bind every artifact
to that compilation, without a second core recipe or registry substitute.
Pi 1.2 removed experimental server/client/protocol workspaces. With approval,
their packing and Unix-handshake contract are retired; supported native SDK,
child/preload/host-peer controls and actual bundled CLI RPC remain required.
Subagents 0.90.0 uses native SDK sessions, not the retired Unix transport.
Pi1.3 fixed the stale install probe upstream, so its local substitution stays retired.
Native install, SDK and actual footer gates remain mandatory.

The pre-retirement 2026-12-09 candidate selected Plannotator **0.29.26**, LSP **0.49.14**,
Chrome DevTools **0.54.7**, BTW **0.66.0** and Goal **0.55.13**. Archimedes
and rpiv-todo stay at 2.16.0, Subagents at 0.90.0, Remote Pi at 0.7.0,
Hunk at stable 0.25.0 and the UX/UI kit at 3.1.1. The 12 refreshed npm
locks were checked against 514 unique registry URL/integrity tuples. The
owner nixpkgs is `81aaf405385a4a2b475fa9983647adf5e057f87b`.
[REA 7.0.0](docs/rea.md) retains the scoped Ghidra 12.2/JDK25 bundle.
[Taste, Cook, and Apple Design](docs/visual-skills.md) stay explicit-only;
the new Emil source changes the package revision but not the installed skill
or reference text. No publication or activation is implied by these checks.

The coding-agent root is `lib/pi/node_modules/@earendil-works/pi-coding-agent`;
its shared peers are hoisted in `lib/pi/node_modules`. Native `remote-pi` links
point at those exact modules. The maintained UI and retirements are described below.
Extensions are built Nix-natively from npm tarballs, managed lockfiles, or pinned
GitHub sources; no runtime/global npm installation is needed.

## RPIV components

Keep `rpiv-todo` as its existing standalone npm package. `overlays.rpiv` provides independent, default-unselected `rpiv-btw`, `rpiv-ask-user-question`, `rpiv-skill-changelog` and `rpiv-skill-create-handoff` outputs; all five appear separately in `pkgs.piPackages`. The two skill-only ports ship no Pi extension, dispatch engine, shell expander or setup command. The source [pin](pkgs/rpiv/pin.json) must match the stable Todo npm Git revision and Git tag; the full updater checks both. No root npm install, speech models or telemetry. Run `nix build --no-link .#checks.x86_64-linux.rpiv-components` to check each selection.

## Community skill packages

The `community-skills` overlay adds `pi-i-have-adhd`, `pi-spec-kit`, `pi-unslop-anything`, `pi-anti-slop` and `pi-humanlayer-skills`; x86_64 Linux additionally exports `pi-raea`, `pi-pixelcore` and `pi-sculta`. The `piPackages` registry omits the `pi-` prefix for these skill bundles. The `cliPackage` passthru for Spec Kit and the three creative CLIs is also declared in `piHomePackages`; Badwater installs just the CLI when its Pi package is selected, not an entire Pi manifest in PATH. [Pins and channels](pkgs/community-skills/pins.json) are checked by the full updater; Sculta stays at its explicit post-rename commit. The native package check is `checks.<system>.community-skills`.

`pkgs.piPackages.charles-skills` exports 26 explicit-invocation skills at upstream commit `82892d82d77269924b7d24d8db0ed327d7e2f4ff`. The macOS-only storage-cleanup skill, upstream installers, eval fixtures and three generated GLBs are omitted. Each skill keeps its shelf, so references and assets stay relative. MIT, CC BY 4.0, Apache and OFL notices are retained; the asset bundle is marked local-only. No pip/npm, renderer, model, hooks or provider setup runs. Copy any template to an authorized writable project before using optional helpers. Update the reviewed pin and selection together and run `checks.<system>.charles-skills` before advancing it.

## OpenAI subscription maximum context

The core package exports reviewed `openaiCodexContextWindows` metadata for
`badwater-ai`'s opt-in `badwater.ai.pi.openai.maxContext` policy. It does not
patch the core/provider or change default limits for other consumers.
[Audited models, retirement caveats and native regression](docs/openai-context.md).
The 2026-11-19 review adds GPT6.2 Astra/Sol at1,050,000 with150k compaction reserve;
Pi 1.8.0 bundles both IDs, and newer cache overlays are tested separately. No
provider/model choice, authentication or live account entitlement is changed.
Run `nix build .#checks.x86_64-linux.openai-context --no-link`; this is offline
metadata/SDK/native-child acceptance, not authenticated 1M backend acceptance.

## Pi package registry

The overlay exposes a registry for declarative Home Manager config:

```nix
pkgs.piPackages.hunk-review
pkgs.piPackages.rpiv-todo
pkgs.piPackages.pi-archimedes
pkgs.piPackages.pi-subagents
pkgs.piPackages.remote-pi
pkgs.piPackages.pi-open-tui
pkgs.piPackages.pi-agy-tether
pkgs.piPackages.ponytail
pkgs.piPackages.pi-wait-what
pkgs.piPackages.pi-lsp
pkgs.piPackages.pi-chrome-devtools
pkgs.piPackages.pi-btw
pkgs.piPackages.pi-goal
pkgs.piPackages.taste-skill
pkgs.piPackages.cook
pkgs.piPackages.apple-design
pkgs.piPackages.badwater-gitlab
# Linux only:
pkgs.piPackages.badwater-screenshot
```

`hunk-review` reuses the skill shipped in Hunk's own flake package; it does not copy or fork the upstream skill. The packaged `pi-archimedes` leaves clipboard images to Pi core and delegation to `pi-subagents`, avoiding duplicate shortcuts and tools.

Archimedes 2.10.4 fixes its footer color upstream. Successful unmodified rendering
tripped the old obsolescence guard, so its info-to-accent patch/negative probe are
retired. This optional package still has mandatory actual rendering, zero-stderr and
timeout checks that block dependent generations.

Each entry is shaped like:

```nix
{
  name = "pi-subagents";
  package = pkgs.pi-subagents;
}
```

## Screenshot evidence

`badwater-screenshot` supplies a passive local MCP and explicit skill on Linux:
headless web/code first, explicit Niri/KDE GUI targets, opt-in focus/clipboard
side effects and separate model-image sharing. It changes no WM policy and
publishes nothing automatically. [Modes, privacy and tests](docs/screenshot.md).

## GitLab client skill

`pkgs.badwater-gitlab` packages an explicit read-first Pi skill and the managed
GLab CLI. It adds no startup extension or MCP proxy; Home Manager owns a disabled
native HTTP MCP entry and the human authorizes each machine separately.
[Package and offline checks](docs/gitlab.md).

## Antigravity tether

`pkgs.piPackages.pi-agy-tether` is the MIT extension at npm **0.1.8**, whose published files match Git `52b0046824b2b7e0d3242677973096b0838257ab`. The checked-in production lock keeps eight npm packages and no duplicate Pi peers or install hooks. The official `agy` executable is separate; adding the extension does not install it or select a model.

The Nix patch skips all startup ACP probing and login discovery. `/agy-doctor` reports local CLI availability; the provider is listed only with a CLI available, using cached/text-only fallback metadata until explicit use. The sign-in link is plain text. The package keeps system instructions in their original role and doesn't work around upstream refusals. The upstream tether documents uncertainty under the vendor's terms; a package build does not verify account access, usage limits, or supported use of the provider. No native image/search opt-in is declared here.

`nix build --no-link .#checks.x86_64-linux.pi-agy-tether` tests installed Pi loading with a missing and a fake CLI, unchanged prompt roles, and no startup process or account access. The regular updater checks new npm artifacts and requires the patch and this gate to continue working.

## Open TUI and retired packages

[Open TUI](https://github.com/OldSuns/pi-open-tui) is packaged from npm 0.4.10 (upstream commit `75068a535e7adb18e4a3ed1d25316361aadeb6aa`). Its only private runtime dependency is `diff`; the Pi peer modules come from the selected host Pi. Automatic footer probes wait for project trust. Use `/open-tui` for its settings. The native CLI/PTY check is `checks.<system>.pi-open-tui`.

Archimedes and its renderer check remain maintained for opt-in consumers. Plannotator, Senior Swarm and Pi video editing are no longer packages or updater targets. The isolated browser for screenshots and the standalone Craft MCP sandbox remain independent of those retired packages.

## UX/UI skills for Pi

`packages.<linux-system>.ux-ui-agent-skills` / `piPackages.ux-ui-agent-skills`
package the reviewed MIT upstream3.1.1 kit as **23** `ux-ui-` skills. Nine preserve
user-only invocation; Claude-only critique/observe/scaffold-project stay omitted.
The supporting immutable kit and scoped managed gate runner install no hooks,
global instructions, agent profiles or MCP server. Source/library/axe data is
local; there is no runtime installer/CDN fallback. The declared browser backend
is Nix Chromium, not an inherited upstream Chrome/52-gate certification.
[Scope, commands, safety, validation and updater](docs/ux-ui-agent-skills.md).
This adds one data/skills export to the previously tested 23 native outputs;
all prior Pi/dependency pins remain fixed in this follow-up. Heavy/Spy opt-in
belongs to badwater-ai/the consumer, not this packaging flake.

## Consumer example

```nix
inputs.pi-nix = {
  url = "git+ssh://git@gitlab.dobryops.com/nix/pi-nix.git";
  inputs.nixpkgs.follows = "nixpkgs";
};

# In nixpkgs overlays:
inputs.pi-nix.overlays.default
```

Then in a `badwater-ai` consumer:

```nix
badwater.ai.pi.packages = with pkgs.piPackages; [
  hunk-review
  pi-open-tui
  pi-subagents
  remote-pi
  ponytail
  pi-wait-what
  pi-lsp
  pi-chrome-devtools
  pi-btw
  pi-goal
];
```

## Apps / development

```bash
nix run .#fmt           # auto-format Nix files with Alejandra
nix run .#fmt -- --check
# Preserve existing Nix configuration while limiting this update's builds:
export NIX_CONFIG="${NIX_CONFIG-}"$'\nmax-jobs = 2\ncores = 4'
nix run .#update        # update all pins/managed locks, then build
nix develop             # installs staged-file Alejandra pre-commit hook
```

For a core-only update, select the approved official stable release tag in
`pi-upstream.url`, run `nix flake update pi-upstream`, then build and run the
isolated integration checks with the core's `nodejs` passthru. The full updater
resolves latest stable Pi/Hunk release tags automatically. This advances the
locked official input; it does not rewrite source/catalog/npm hashes here.

`nix run .#update` remains the full updater (including nixpkgs/Hunk inputs):

```text
pi-coding-agent
pi-vim
hunk-review (Hunk flake input)
rpiv-todo
pi-archimedes
pi-subagents
remote-pi
pi-open-tui
ponytail
pi-wait-what
pi-lsp
pi-chrome-devtools
pi-btw
pi-goal
badwater-gitlab / badwater-screenshot (including its isolated browser and axe-core)
badwater-craft-mcp
ux-ui-agent-skills (23 portable skills + immutable kit/scoped QA runtime)
```

Use this Nix workflow, not a global npm install or imperative `pi update`.
Local package version labels need not change for their dependency builds to move.

REA is also refreshed through this same full updater (standalone CLI/MCP,
not a Pi extension). Full update now requires x86_64-linux to realize its
complete native backend bundle, refusing other hosts before mutating pins.
Its separate managed dependency lock is regenerated with lifecycle scripts
and optional Frida excluded, while retaining native PTY platform dependencies.
Run `python3 tests/rea-audit.py` for the explicit online parent/dist-tag and
complete dependency URL/integrity audit; save output outside the source tree.

The updater refreshes Hunk's transitive flake inputs as well as nixpkgs/Hunk:
`hunk/bun2nix`, `hunk/systems`, `hunk/bun2nix/flake-parts`, and
`hunk/bun2nix/treefmt-nix`. The final graph has no additional unfollowed paths.
If GitHub's anonymous release API is rate-limited, Ponytail's latest stable tag
is resolved through the public latest-release redirect instead.
All ten extension npm locks and REA's separate lock are regenerated from package manifests, discarding
published lockfiles/shrinkwraps even when the top-level version is unchanged.
Upstream dependency constraints and existing dev/peer filtering are preserved:
Chrome retains tui-kit `^0.59.0` → `0.59.0`; btw/goal now declare `^0.69.0`
and resolve `0.69.0`, not an incompatible newer dist-tag. Pi core and Hunk retain their matching upstream build locks.
Update builds retain GC roots in a printed temporary directory outside the repo;
remove that directory when the outputs are no longer needed.

`pi-search` and `pi-search-mcp` remain local code and are build-validated against
the refreshed nixpkgs dependencies without an invented upstream version.

### Current private candidate (2026-11-18)

The full refresh selects official Pi **1.5.2**, all owned releases/eleven managed
locks, and new nixpkgs/Hunk dependencies. All 23 native exports, native checks and
private installed CLI/SDK/resource tests pass. REA6.9's bundled dependencies are
re-resolved with integrity; schema packing returns to upstream ownership.
[Versions, repairs, evidence and limits](docs/update-2026-11-18.md). Publish only
`chore/update-ai-tooling-2026-11-18`; mains/public mirrors and activation remain
approval-gated. ArtCraft pins are held. Consumer-followed acceptance is separate.

### Historical integration candidate (2026-11-05)

The full updater selects official stable Pi **1.5.0**, all registered package
releases and 11 managed npm locks; all 23 native exports build. The update includes
axe-core, the newer local MCP packages and a REA-scoped compatible Ghidra pin.
**461** unique dependency tuples and parent constraints were audited. See
[versions, schema bridge, native compatibility and bounded checks](docs/update-2026-11-05.md).
This candidate stays on a private feature branch until operator rebuild/testing
and separate main/mirror approval. The complete Craft update adds a narrow
[Craft native-runtime compatibility fixes](docs/craft-update-2026-11-05.md),
not new Pi/extension/model versions or broader runtime permissions.
Historical receipts below are not current acceptance.

### Historical update (2026-10-29)

The refreshed nixpkgs supplies Python MCP2.3. Local search uses its supported
low-level callbacks, retaining schema validation, tool names and error results.
The video MCP frontend only renames the removed FastMCP import/class to the
public MCPServer API; all38 tool descriptions/input/output schemas are unchanged.
Craft's custom JSON bridge and backend/media policy are untouched.

Run `tests/search-mcp.mjs <pi-search> <pi-search-mcp>` and
`tests/video-mcp.mjs <badwater-video>` with the managed Node in the private
sandbox below; search additionally requires managed `/usr/bin/env` and Bash on
PATH for its installed wrapper. These exercise sequential actual stdio
initialize/list and search's empty-query/negative calls, never a web query or
video tool. `tests/mcp-stdio.mjs` keeps stdin open until each response arrives:
MCP2 cancels pending work on EOF, so pipelined startup-only success is not enough.
Run `tests/video-mcp-image.py` with `badwater-video.python` in the same private
sandbox for synthetic Image content serialization, without media/backend calls.

### Historical checked pins (2026-10-08)

The full updater selects official Pi **1.0.4 → 1.1.0** from `stable`,
matching tag `v1.1.0` and npm latest. The official recipe and the local
same-compilation SDK-artifact bridge are unchanged.

| Package | Previous → current |
| --- | --- |
| plannotator-pi-extension | 0.28.7 → 0.28.8 |
| ponytail | 4.13.0 → 5.0.0 |

Pi-vim 0.14.2, rpiv-todo 2.12.0, Archimedes 2.9.3, subagents 0.76.1,
remote-pi 0.7.0, wait-what 0.13.1, LSP 0.49.9, Chrome 0.54.0, btw 0.61.1
and goal 0.54.11 were checked and remain current. All ten managed npm locks
were regenerated: Archimedes, Plannotator and remote-pi changed; seven remain
byte-identical. All **400** unique dependency versions/tarballs/integrities
match registry metadata; normalized root constraints still match the published
manifests. Existing host-peer repairs and negative controls remain unchanged.

Root nixpkgs `7dd199b0e2993e37b4775ed66b1c291699608c9f` and Hunk
`9566e33d930e8844a0fe910e7b9d0f822b0728cb` (0.23.0) remain at their audited
targets. Only Hunk's treefmt-nix descendant advances to
`0585216029b53d58eb9e0b52df274034c6ce26e8`; all follows are preserved.
The official Pi release still pins Intel-Darwin nixpkgs to `c19db427…`.
Its channel head is newer (`2bd3427b…`), but this release-owned descendant
is intentionally retained rather than independently refreshed or flattened.

The native SDK lifecycle, separate Unix handshake, full host-peer identities,
all packaged resources and installed bundled-CLI RPC startup/shutdown pass
with empty stderr and zero warnings. Twelve workspace archives come from one
offline compilation; installed durable/protocol/client/server files match it.
These are isolated package checks, not authenticated or full interactive use.
Chrome's conditional additive codemode default remains owned by `badwater-ai`.

### Historical checked pins (2026-10-02)

| Package | Previous → current |
| --- | --- |
| pi-coding-agent | 0.99.2 → 1.0.0 |
| pi-vim | 0.14.2 (unchanged) |
| hunk-review (Hunk) | 0.23.0 (unchanged version; source refreshed) |
| rpiv-todo | 2.12.0 (unchanged) |
| pi-archimedes | 2.9.0 (unchanged; 12 exact component pins audited) |
| pi-subagents | 0.74.0 (unchanged; Pi 1.0 resolver compatibility patch) |
| remote-pi | 0.7.0 (unchanged; dependency lock refreshed) |
| plannotator-pi-extension | 0.27.24 → 0.27.25 |
| ponytail | 4.10.0 → 4.10.1 |
| pi-wait-what | 0.13.1 (unchanged) |
| pi-lsp | 0.49.8 → 0.49.9 |
| pi-chrome-devtools | 0.53.4 (unchanged) |
| pi-btw | 0.61.1 (unchanged) |
| pi-goal | 0.54.8 (unchanged) |

All ten managed locks were regenerated; seven are identical. Plannotator, LSP
and remote-pi changed; all filtered root constraints and 395 unique resolved
npm dependency versions/tarballs/integrities were checked against registry metadata.
All six final flake pins were checked against their declared upstream refs.
Nixpkgs moved to `c9fe7d12cd78d1adcd12dd15e24432dde5b155a0`, Hunk to
`f4beb1650c7cab6ca8accc171383d2110f80f71c`, and Hunk's flake-parts to
`024633cd702b10285db5cb19b40ad48d2399ba60`; the other three transitive pins
are unchanged. The final graph retains the four audited Hunk paths above and
all existing follows, with no additional unfollowed sources. The initial root
refresh briefly introduced bun2nix's import-tree and separate nixpkgs-lib pins;
the existing transitive refresh removed them. Hunk still uses
`stdenv.hostPlatform.isLinux`, without consumer warning suppression.
Pi's npm latest and GitHub latest release both report 1.0.0; the build uses tag
`v1.0.0` (`a13d35a742c6ef8462812a28fbe1d8c8b7431c32`), its workspace lock and
integrity-pinned matching npm model catalog, not a substitute release asset.

### Historical Pi 1.1 host-peer and regression contract

The description below records the preceding acceptance, including its now-retired
experimental Unix stack and footer patch/probe. For current Pi 1.2 interfaces,
complete host inventory and retained behavioural gates, see
[the current update](docs/update-2026-10-14.md). Do not treat old Unix/probe success
as current acceptance or restore an obsolete patch.

`remote-pi` 0.7.0 still declares Pi core/TUI and typebox as private dependencies
upstream. `pkgs/remote-pi/host-peers.jq` normalizes only these three packages to
wildcard peers, shared by the updater and build. Its managed lock contains no
private host copies. The output links the exact host modules for its native ESM
and standalone CLI consumers, which cannot rely on Pi's extension aliases.
`rpiv-todo` 2.12.0 fixes its typebox peer upstream; no local patch is needed.
Other package constraints remain unchanged.

Pi 1.0 removed `pi-agent-core/node`. Subagents 0.76.1 now marks that export
optional upstream, skipping it only when the host does not declare it; a
declared missing target still fails. The obsolete 0.74-only local patch is
removed. The regression permits exactly that one optional descriptor, requires
all twelve current aliases and host identities, and restores a mandatory
obsolete alias as a failure control. No required-peer filtering or substitute
module is introduced.

- `python3 tests/update.py` (bash/jq required) checks the updater offline,
  including shared peer normalization, the copy-free remote-pi lock and removal
  of the retired alias patch.
- `tests/remote-pi-host-peers.mjs` checks native ESM realpath/module identity,
  both standalone CLI import/help paths, and negative controls for the old
  manifest warning and a manifest-only repair retaining conflicting copies.
  Use Node's `--experimental-import-meta-resolve` flag for this test's explicit
  parent-URL resolution; CJS `require.resolve` does not support these ESM-only
  exports.
- `tests/load-extensions.mjs` checks every packaged factory/resource and rejects
  all host-peer warnings. All 13 selections and their combined load passed
  (12 factories, 10 skills, 6 templates), with empty stderr. Subagents 0.74 also
  fixes the previous standalone-SDK host-detection warning upstream.
- `tests/subagents-host-peers.mjs` exercises the installed native preload,
  `JITI_ALIAS`, real `subagent-runner-bootstrap.js` heavy import, and absent-alias
  negative control, plus restoration of the obsolete alias as a failure control.
  Its uninjected background SDK factory creates/disposes an
  in-memory session with startup/shutdown hooks, without prompting. All 12
  current aliases resolve to Pi 1.1.0. The matching server/client `/unix`
  handshake is tested separately, not misidentified as subagents' transport.
- `tests/bundled-cli.mjs` runs the actual installed `bin/pi` (the bundled Node
  entrypoint), loads packaged extensions, checks RPC startup/EOF shutdown and
  resource commands, and rejects stderr/warnings/errors. It never sends a
  prompt. Archimedes 2.9 removed its MCP component upstream; the inert fixture
  retains `archimedes.mcp.enabled=false`, checks actual component/plugin absence,
  exercises its remaining session-start lazy handler and checks exactly one
  builtin `/mcp`.
  Clipboard-image/delegation exclusions remain intact. For an already generated
  isolated Home Manager fixture, pass `<core> --existing-settings` instead of
  package paths. This retains its package selection, extensions and preferences,
  appends only the inert probe, rejects settings mutation and restores the original
  settings bytes. Never point it at a live home.

- `tests/archimedes-footer.mjs <core> <archimedes>` loads the installed footer
  through Pi's extension loader and executes its real component factory/render
  with Pi's actual dark/light themes. A clean synthetic Git repository is one
  commit ahead of a local upstream (no remote/push). It requires a visible,
  accent-colored `↑1`, bounded line widths and zero logged errors/warnings across
  seven thinking levels and widths 80/200, then disposes the component and runs
  shutdown. The unpatched package fails with `Unknown theme color: info`.
  This closes a gap in the RPC check, which intentionally does not render
  custom footers; it is not a complete interactive terminal or provider test.

`checks.<system>.archimedes-footer` is the **checked Archimedes package itself**
(on x86_64-linux, aarch64-linux and aarch64-darwin). Run
`nix build .#checks.x86_64-linux.archimedes-footer -L` or `nix flake check -L`.
The package runs these gates in the Nix build sandbox, with cleared environment,
private HOME/cwd/temp and managed Node/Git. They are not optional passthru tests:
Home Manager/system generations depending on this package also fail if a gate
fails, even when `nix flake check` was not run. The derivation depends on
`pkgs.pi-coding-agent`, so changing either package invalidates the checked build.

Before applying the color patch, `--probe-unpatched` runs the real footer without
requiring the local accent choice. Exit 42 is reserved for the precisely verified
caught `Unknown theme color: info` failure. All 28 successful unpatched renders
instead fail the package with `PI_ARCHIMEDES_PATCH_OBSOLETE`: upstream Archimedes
or Pi has made the workaround unnecessary. Review/remove the color substitution
and this negative probe, retaining an appropriate successful-render regression.
Other probe failures report `PI_ARCHIMEDES_UPSTREAM_PROBE_FAILED`, not proof that
the patch is needed. After fixup, the mandatory install check requires all 28
patched renders, completion marker and empty stderr; failure reports
`PI_ARCHIMEDES_FOOTER_REGRESSION`. Each invocation has a 60-second deadline;
a stuck loader/shutdown also fails explicitly. Logs name both store paths. Never disable the
gates to complete an update. The mirror-only GitLab pipeline remains unchanged;
non-native check declarations are not claims of execution on this Linux host.

Run runtime checks only in an empty, private filesystem **and** network
namespace. An empty HOME or `unshare -Urn` alone does not isolate absolute home
paths and host Unix sockets. Inspect startup hooks and installed wrappers when
upgrading; never reuse live settings/auth. For example, on Linux:

```bash
export NIX_CONFIG="${NIX_CONFIG-}"$'\nmax-jobs = 2\ncores = 4'
roots=$(mktemp -d)
nix build .#pi-coding-agent --out-link "$roots/core"
nix build .#remote-pi --out-link "$roots/remote"
nix build .#rpiv-todo --out-link "$roots/todo"
nix build .#pi-coding-agent.nodejs --out-link "$roots/node"
nix build --inputs-from . nixpkgs#bubblewrap --out-link "$roots/bwrap"
node="$(readlink -f "$roots/node")/bin/node"
core=$(readlink -f "$roots/core")
remote=$(readlink -f "$roots/remote")
todo=$(readlink -f "$roots/todo")
fixture=$(mktemp -d)
"$roots/bwrap/bin/bwrap" --unshare-all --die-with-parent --new-session \
  --ro-bind /nix/store /nix/store --proc /proc --dev /dev --tmpfs /tmp \
  --bind "$fixture" /fixture --ro-bind "$PWD/tests" /tests --chdir /fixture \
  --clearenv --setenv HOME /fixture --setenv PATH "$(dirname "$node")" \
  --setenv PI_OFFLINE 1 "$node" --experimental-import-meta-resolve \
  /tests/remote-pi-host-peers.mjs "$core" "$remote" "$todo"
rm -rf "$fixture"
```

Use a fresh fixture with the same sandbox for `load-extensions.mjs` or
`bundled-cli.mjs`, passing the core then the desired package store paths;
`subagents-host-peers.mjs` takes core and subagents. Only the native peer test
needs the experimental resolver flag. Keep build roots until validation ends.

For the footer check, also expose managed Git and `/bin/sh` (its Git status
helper uses `execSync`); never bind the host's `/bin` or live working directory:

```bash
nix build .#pi-archimedes --out-link "$roots/archimedes"
nix build --inputs-from . nixpkgs#git --out-link "$roots/git"
nix build --inputs-from . nixpkgs#bash --out-link "$roots/bash"
fixture=$(mktemp -d)
"$roots/bwrap/bin/bwrap" --unshare-all --die-with-parent --new-session \
  --ro-bind /nix/store /nix/store --proc /proc --dev /dev --tmpfs /tmp \
  --dir /bin --ro-bind "$(readlink -f "$roots/bash")/bin/bash" /bin/sh \
  --bind "$fixture" /fixture --ro-bind "$PWD/tests" /tests --chdir /fixture \
  --clearenv --setenv HOME /fixture --setenv GIT_CONFIG_NOSYSTEM 1 \
  --setenv PATH "$(dirname "$node"):$(readlink -f "$roots/git")/bin" \
  --setenv PI_OFFLINE 1 "$node" /tests/archimedes-footer.mjs \
  "$core" "$(readlink -f "$roots/archimedes")"
```

All 16 native outputs were realized on `x86_64-linux`. Local search usage and
MCP initialize/list-tools/empty-query checks passed without a web query; their
nixpkgs dependencies remain ddgr 2.2, Python 3.14.7 and MCP 1.29.0.
Installed Pi 1.1.0's MCP name function still maps the `web-search` server and
`web_search` tool to exactly `mcp__web_search__web_search`.
All derivations also evaluated on `aarch64-linux` and `aarch64-darwin`, without
cross-build claims. `nix flake check --no-build --all-systems` evaluates the
flake; it is not an additional realization (and retains the existing six app
`meta` warnings). Independent redacted Gitleaks and offline TruffleHog passed.
These gates do not cover full TUI workflows, model/provider calls, browser/LSP
services, remote placement, daemon fleet operations or hardware.

Downstream consumers must refresh their followed nixpkgs and Hunk inputs plus
the four transitive Hunk paths above, not just the pi-nix revision. Preserve
`badwater-ai`'s package symlinks and Archimedes image-paste/subagent exclusions;
revalidate generated MCP configuration and the selected MCP implementation
separately from factory loading. Private update branches are not mirrored: the mirror pipeline
only publishes default-branch pushes. Local builds do not establish published
GitLab integration or deployed-state compatibility.

Validated outputs:

```text
pi-coding-agent
pi-vim
pi-search
pi-search-mcp
hunk-review
rpiv-todo
pi-archimedes
pi-subagents
remote-pi
plannotator-pi-extension
ponytail
pi-wait-what
pi-lsp
pi-chrome-devtools
pi-btw
pi-goal
```

## REA native/static reverse engineering

`packages.x86_64-linux.rea` / `overlays.rea` exports `rea` **6.9.0**, the
verified stable `rea-agents` npm release from [morluto/rea](https://github.com/morluto/rea).
It is a standalone CLI/MCP package, **not** a Pi extension/registry entry.
Manual stdio MCP interface: command `${rea}/bin/rea`, arguments `["mcp"]`.
The matching skill and all references are at
`${rea}/share/rea/skills/reverse-engineer-anything`.
Policy/opt-ins and additive MCP ownership belong to `badwater-ai`/the consumer,
not to this flake; package installation does not configure any agent.

The approved free Linux bundle supplies a REA-only Ghidra 12.1.4/JDK21 pin,
Rizin 0.9.1, GNU binutils 2.46, procps/util-linux, built-in static JS/Electron/.NET and
artifact parsers, plus the real integrity-pinned native `@lydell/node-pty` addon.
Managed Node22.23.5 satisfies REA's declared engine bound.
**Frida, Android, firmware extraction engines, browsers, packet/signal capture
backends and pwntools/pwndbg/GDB are intentionally omitted.** Hopper/IDA/Kuna
and proprietary licenses/installers are not supplied. The full 255-tool catalog
and six prompts remain discoverable; availability/error reporting is not a
claim that every tool can run. No capture/ptrace permissions, services or host
policy changes are made. Active operations still need explicit task approval.
REA runs with the invoking user's permissions; this wrapper is not a sandbox.

Only x86_64-linux is advertised: the chosen Ghidra archive supplies a Linux
x86-64 native decompiler, not ARM Linux. Darwin/ARM CLI-only support is not
misrepresented as support for this complete bundle. Ghidra/JDK/provider paths
are supplied declaratively; upstream uses private writable session/cache/home
and optional extension snapshots, not store rewrites. Setup, update, uninstall
and MCP registration helpers are refused; never use `npx`, global npm or a
runtime installer to manage this package. Nix owns updates/configuration.

`nix build .#checks.x86_64-linux.rea --no-link` runs mandatory installed CLI,
Ghidra-scoped health, exact MCP definitions/prompts, native-addon import,
synthetic JS and synthetic ELF Ghidra/Rizin/objdump static regressions. The ELF
is never executed. These are package tests, not live attachment, network,
browser, device, credential or interactive-workflow acceptance. Use the private
filesystem/network sandbox documented above for manual runtime tests.
[Source/license/update/safety details](docs/rea.md).

## Standalone Craft MCP

`badwater-craft-mcp` supplies the private namespace launcher for verified native Craft apps. FigCraft runs headless with native automation roots inside the existing Bubblewrap network/filesystem isolation; it never attaches to the desktop or connects to Figma. Consumers must select it explicitly. `tests/craft-native/run.py --paths PATHS.json` exercises confinement and the thirteen supported apps with synthetic input, including a FigCraft project save/export and rejected outside-root access. No Pi video worker, model weights or swarm runtime is required.
