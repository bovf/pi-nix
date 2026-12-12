# REA (Reverse Engineer Anything)

Packages [morluto/rea](https://github.com/morluto/rea) from the verified npm release `rea-agents@7.1.0` (commit `57fb885602b99388366fd3a55d2c0dbf3ac12ac3`) on `x86_64-linux`.

The recipe strips bundled `node_modules` from the upstream tarball and builds from the integrity-locked `pkgs/rea/package-lock.json` (filtered by `pkgs/rea/package-filter.jq`) with lifecycle scripts disabled and optional Frida excluded. Native `@lydell/node-pty-linux-x64` is patched against Nix `libstdc++` and `libgcc`. Node 22 from nixpkgs satisfies the manifest's engine constraint.

## Exports and bundled backends

`packages.x86_64-linux.rea` provides `bin/rea`, the skill tree at `share/rea/skills/reverse-engineer-anything`, and passthru metadata (`skillRelativePath`, `mcpArgs = ["mcp"]`, `runtimeBackends`, `nodejs`).

| Backend | Pin | Role |
| --- | --- | --- |
| Ghidra (REA-scoped pin in `overlays/rea/ghidra.json`) | 12.2 | Native static analysis and decompilation bridge |
| OpenJDK | 25 | JDK required by Ghidra 12.2 |
| Rizin | nixpkgs | One-shot static inspection |
| GNU binutils, `procps`, `util-linux` | nixpkgs | Disassembly and process metadata helpers |

The REA-scoped Ghidra derivation rebuilds the native C++ decompiler and Sleigh compilers from the hash-verified Ghidra archive so Nix patching does not break decompilation, without changing the host's JDK or Ghidra packages.

The wrapper prefixes these tools and sets default values for `GHIDRA_INSTALL_DIR`, `JAVA_HOME`, `REA_ANALYSIS_PROVIDER=ghidra`, `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1`, and `REA_CLI_RETAINED_EVIDENCE_BYTES=0` (so over-budget CLI evidence is only saved to disk if explicitly enabled).

Optional Frida, Android/JADX/adb, firmware extractors, browser/packet capture tools, GDB/pwndbg, and commercial tools (IDA, Hopper, JEB) are intentionally not installed. REA 7.1.0 advertises 285 MCP tools and 6 prompts, including tools whose optional backends are absent; check actual tool availability rather than catalog count.

## Safety and packaging boundaries

The wrapper refuses imperative setup, update, uninstall, and `mcp add` / `mcp remove` commands so Nix and Home Manager stay the sole owners of registration and packages. The skill includes a Nix distribution header overriding upstream npm setup steps.

Installing or discovering REA grants no permission to attach to processes, inspect private binaries, capture traffic, or share binary output with a model.

## Checks

```sh
nix build .#checks.x86_64-linux.rea --no-link
python3 tests/rea-audit.py   # optional online npm integrity audit; write output outside the repo
```

The Nix check verifies the installed CLI, Node version bound, registration refusals, Ghidra 12.2 decompiler bridge, Rizin, and offline stdio MCP discovery in a private namespace. Non-`x86_64-linux` systems are not advertised for this bundle.
