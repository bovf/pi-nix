// Offline SDK discovery in a temporary HOME. No messages, real project or agent hooks.
import assert from "node:assert/strict";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
const [core, ...packages] = process.argv.slice(2);
assert([5,8].includes(packages.length));
assert.equal(process.env.PI_OFFLINE, "1");
const dir = join(process.env.HOME, ".pi/agent");
await mkdir(dir, {recursive:true});
await writeFile(join(dir,"settings.json"),JSON.stringify({packages}));
const sdk = await import(pathToFileURL(core+"/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/index.js"));
const cwd = process.cwd();
const loader = new sdk.DefaultResourceLoader({cwd, agentDir:dir, noContextFiles:true,
  settingsManager:sdk.SettingsManager.create(cwd,dir,{projectTrusted:false})});
await loader.reload();
const {skills, diagnostics} = loader.getSkills();
assert.deepEqual(diagnostics, []);
const expected = ["i-have-adhd","spec-kit","unslop-anything","antislop","antislop-code","antislop-copywriting","antislop-human","antislop-layoutmobile","antislop-pixel","antislop-ui",
 "build-iterated-agentic-loop","design-control-loop","improve-claude-md","narrow-react-prop-types","rpi","show-me","visual-pr"];
if (packages.length===8) expected.push("raea","pixelcore","sculta");
assert.deepEqual(skills.map(s=>s.name).sort(),expected.sort());
for (const s of skills) assert.equal(s.disableModelInvocation,true,s.name);
const {errors,warnings,extensions} = loader.getExtensions();
assert.deepEqual(errors,[]); assert.deepEqual(warnings,[]); assert.equal(extensions.length,1);
assert.deepEqual([...extensions[0].commands.keys()],["i-have-adhd"]);
for (const pkg of packages) assert((await readFile(join(pkg,"LICENSE"),"utf8")).length>100);
console.log("PASS",expected.length,"explicit Pi skills; only the opt-in i-have-adhd extension registers a command");
