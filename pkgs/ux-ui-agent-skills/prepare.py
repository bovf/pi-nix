"""Declare Nix Chromium/local assets; reject implicit CDN/spec acquisition."""
import sys
from pathlib import Path

root = Path(sys.argv[1])
chromium = sys.argv[2]
assert chromium.startswith("/nix/store/")
for name in ["scripts/_browser.mjs", "scripts/measure_render.mjs", "scripts/verify_mobile_first.mjs",
             "scripts/screenshot_docs.mjs", "tests/helpers/preflight.mjs"]:
    path = root / name
    text = path.read_text()
    assert "chromium.launch({ channel: 'chrome' })" in text, name
    text = text.replace("chromium.launch({ channel: 'chrome' })",
                        f"chromium.launch({{ executablePath: {chromium!r} }})")
    text = text.replace("chromium.launch()", f"chromium.launch({{ executablePath: {chromium!r} }})")
    text = text.replace("Fix: npm install && npx playwright install chrome",
                        "Fix: rebuild the Nix-managed UX/UI package; no runtime installer is supported")
    path.write_text(text)

path = root / "scripts/axe_audit.mjs"
text = path.read_text()
old = "else await page.addScriptTag({ url: 'https://cdnjs.cloudflare.com/ajax/libs/axe-core/4.10.2/axe.min.js' });"
assert text.count(old) == 1
text = text.replace(old, "else throw new Error('Nix-managed local axe-core is missing; refusing CDN fallback');")
text = text.replace("Fix: npm install (axe-core is a devDependency)", "Fix: rebuild the Nix-managed UX/UI package")
path.write_text(text)

path = root / "scripts/library.mjs"
text = path.read_text()
needle = "async function download(index, slug) {\n"
assert text.count(needle) == 1
text = text.replace(needle, needle + "  throw new Error('Nix owns all library specs; rebuild the package rather than downloading or repairing it');\n")
path.write_text(text)
