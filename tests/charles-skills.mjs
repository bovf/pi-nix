// Offline SDK discovery of the explicit skill manifests, without running a skill.
import assert from "node:assert/strict";
import { access, mkdir, readFile, readdir, writeFile } from "node:fs/promises";
import { basename, join } from "node:path";
import { pathToFileURL } from "node:url";

const [core, pkg, names] = process.argv.slice(2);
const reviewed = JSON.parse(await readFile(names, "utf8"));
assert.equal(reviewed.length,26);
const manifest = JSON.parse(await readFile(join(pkg,"package.json"), "utf8"));
assert.deepEqual(manifest, {name:"pi-charles-skills",pi:{skills:reviewed.map(path=>"./skills/"+path+"/SKILL.md")}});
assert.deepEqual((await readdir(pkg)).sort(), ["LICENSE","UPSTREAM.md","nix-support","package.json","skills"]);
for (const missing of ["skills/qol/charles-storage-cleanup",
  "skills/drops/charles-hero-effects/scripts/install-canvas-ui.sh",
  "skills/editing/charles-3d-explainers/kit/models/head.glb",
  "skills/editing/charles-3d-explainers/kit/models/hand.glb",
  "skills/editing/charles-3d-explainers/kit/models/hand-sculpt.glb"]) {
  await assert.rejects(access(join(pkg,missing)), {code:"ENOENT"});
}
for (const present of ["nix-support/badwater-local-only","skills/design/charles-create-graphics/kit/README.md",
  "skills/editing/charles-3d-explainers/kit/textures/earth/NOTICE.md"]) await access(join(pkg,present));
const agent = join(process.env.HOME,".pi/agent");
await mkdir(agent,{recursive:true});
await writeFile(join(agent,"settings.json"),JSON.stringify({packages:[pkg]}));
const sdk = await import(pathToFileURL(core+"/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/index.js"));
const cwd = process.cwd();
const loader = new sdk.DefaultResourceLoader({cwd,agentDir:agent,noContextFiles:true,extensionFactories:[],
  settingsManager:sdk.SettingsManager.create(cwd,agent,{projectTrusted:false})});
await loader.reload();
const {skills,diagnostics}=loader.getSkills();
assert.deepEqual(diagnostics,[]);
assert.deepEqual(skills.map(s=>s.name).sort(),reviewed.map(p=>basename(p)).sort());
for(const skill of skills) assert.equal(skill.disableModelInvocation,true,skill.name);
const {errors,warnings,extensions}=loader.getExtensions();
assert.deepEqual([errors,warnings,extensions],[[],[],[]]);
console.log("PASS 26 explicit Charles skills from the installed package; zero extensions or startup actions");
