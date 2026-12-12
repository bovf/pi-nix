# Badwater Screenshot

`packages.<system>.badwater-screenshot` is a Linux-only stdio MCP server and explicit-invocation Pi skill (`/skill:badwater-screenshot`). It installs no startup extension, changes no window manager settings, and attaches to no personal browser profile.

## Tools

- `screenshot_capabilities`: reports available backends and limits without querying the desktop.
- `screenshot_targets`: lists Niri or KDE window/output IDs (titles omitted by default) with an optional PID filter.
- `screenshot_capture`: captures explicit `web`, `code`, `window`, `screen`, or `region` targets and returns private metadata, not pixels.
- `screenshot_read_capture`: returns metadata by default, and returns a PNG (optionally cropped) only when `share_with_model=true` is passed explicitly.

Headless `web` and `code` modes run in the package's own isolated Chromium helper with no personal cookies or DevTools bridge. Code mode renders at most 40 escaped source lines and records the file hash.

## GUI focus and storage

On Niri, capturing an unfocused window by ID does not change focus, but Niri's native API writes to the clipboard unless you opt in explicitly or use output/region/headless capture. On KDE, Spectacle runs in background mode; unfocused windows require `allow_focus=true`, save the previous focus state to `focus-before.json`, and restore it in `finally` unless the user changed focus first. Non-interactive coordinate regions fail on KDE rather than capturing the whole screen.

Captures are saved as re-encoded PNGs with metadata receipts under `$XDG_STATE_HOME/badwater-screenshot/captures/<id>` (directories `0700`, files `0600`).

## Check

```sh
nix build .#checks.x86_64-linux.badwater-screenshot --no-link
```

Covers backend unit tests, Pi stdio MCP/skill loading, and synthetic headless Chromium web/code captures inside an isolated namespace. Live Niri/KDE desktop capture remains a manual check.
