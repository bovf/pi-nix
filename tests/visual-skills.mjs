// Installed Pi discovery only. No prompts, model calls, or real targets.
import assert from "node:assert/strict";
import { mkdir, readFile, access, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const [core, taste, cook, apple] = process.argv.slice(2);
const root = `${core}/lib/pi/node_modules/@earendil-works/pi-coding-agent`;
const pi = await import(pathToFileURL(`${root}/dist/index.js`));
assert.equal(process.env.PI_OFFLINE, "1");
const agentDir = join(process.env.HOME, ".pi", "agent");
await mkdir(agentDir, { recursive: true });
await writeFile(join(agentDir, "settings.json"), JSON.stringify({ packages: [taste, cook, apple] }));
const cwd = process.cwd();
const settingsManager = pi.SettingsManager.create(cwd, agentDir, { projectTrusted: false });
const loader = new pi.DefaultResourceLoader({ cwd, agentDir, settingsManager, noContextFiles: true });
await loader.reload();
const { skills, diagnostics } = loader.getSkills();
assert.deepEqual(diagnostics, []);
assert.deepEqual(skills.map(s => s.name).sort(), ["apple-design", "cook", "design-taste-frontend"]);
assert.deepEqual(loader.getExtensions().extensions, []);
assert.deepEqual(loader.getExtensions().errors, []);
assert.deepEqual(loader.getExtensions().warnings, []);
for (const [pkg, name, paths] of [
  [taste, "design-taste-frontend", ["scripts/gate.mjs", "references/gate.md", "library/palettes.json", "assets/starter.html", "assets/photos/photos.json"]],
  [cook, "cook", ["references/loop-and-critics.md", "templates/brief.md", "scripts/side-by-side.mjs"]],
  [apple, "apple-design", ["references/animation-performance.md"]],
]) {
  const manifest = JSON.parse(await readFile(join(pkg, "package.json"), "utf8"));
  assert.deepEqual(manifest.pi, { skills: ["./skills"] });
  assert.match(await readFile(join(pkg, "LICENSE"), "utf8"), /MIT License/);
  const skill = skills.find(s => s.name === name);
  assert.equal(skill.disableModelInvocation, true);
  const skillDir = join(pkg, "skills", name);
  assert.equal(skill.filePath, join(skillDir, "SKILL.md"));
  const file = await readFile(skill.filePath, "utf8");
  assert.doesNotMatch(file.split("---\n", 3)[1], /(?:hooks|Stop):/);
  for (const path of paths) await access(join(skillDir, path));
  if (name === "apple-design") {
    assert.match(file, /`references\/animation-performance\.md`/);
    assert.doesNotMatch(file, /\.\.\/animation-performance\/SKILL\.md/);
    assert.match(await readFile(join(skillDir, paths[0]), "utf8"), /^# Animation Performance$/m);
    assert.match(await readFile(join(pkg, "LICENSE"), "utf8"), /Emil Kowalski/);
    await assert.rejects(access(join(pkg, "bin")), { code: "ENOENT" });
  }
}
console.log("PASS three explicit-only skills, unregistered companion reference, and no loaded extensions or hooks");
