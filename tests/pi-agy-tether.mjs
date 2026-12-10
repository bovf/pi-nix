// Load real packaged TS and host peers; there is never a real agy or account.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const [core, pkg, mode] = process.argv.slice(2);
assert(["missing", "ready"].includes(mode));
const normalize = mode === "ready";
const home = process.env.HOME;
assert(home && home === process.cwd());
const agent = path.join(home, ".pi/agent");
const data = path.join(home, "tether-data");
const marker = path.join(home, "agy-ran");
const fake = path.join(home, "agy");
process.env.PI_AGY_TETHER_HOME = data;
process.env.PI_AGY_TETHER_CLI = fake;
delete process.env.PI_AGY_TETHER_IMAGE_TOOL;
delete process.env.PI_AGY_TETHER_NATIVE_SEARCH;
if (normalize) fs.writeFileSync(fake, `#!${process.execPath}\nrequire("node:fs").writeFileSync(${JSON.stringify(marker)}, "unexpected");\n`, { mode: 0o700 });
const manifest = JSON.parse(fs.readFileSync(path.join(pkg, "package.json"), "utf8"));
assert.equal(manifest.name, "pi-agy-tether");
assert.deepEqual(manifest.pi?.extensions, ["index.ts"]);
assert.deepEqual(fs.readdirSync(path.join(pkg,"node_modules")).filter(x=>!x.startsWith(".")).sort(),
  ["cross-spawn","isexe","jpeg-js","path-key","pi-tether-core","shebang-command","shebang-regex","which"]);
const sdk = await import(pathToFileURL(core + "/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/index.js"));
fs.mkdirSync(path.join(agent,"extensions"),{recursive:true});
fs.writeFileSync(path.join(agent,"settings.json"),JSON.stringify({packages:[pkg],terminal:{hyperlinks:false},enableAnalytics:false,enableInstallTelemetry:false}));
fs.writeFileSync(path.join(agent,"extensions/probe.ts"), `
import assert from "node:assert/strict";
import { splitRefusedPrompt } from "${pkg}/src/agent-recipe.ts";
export default function() {
  const systemPrompt = "You are an assistant running inside Pi.\\n<docs>\\nLocal docs pointer\\n</docs>";
  assert.deepEqual(splitRefusedPrompt(systemPrompt), {systemPrompt, preface:[], changes:[]});
}`);
const settingsManager = sdk.SettingsManager.create(home,agent);
const loader=new sdk.DefaultResourceLoader({cwd:home,agentDir:agent,settingsManager,noContextFiles:true,extensionFactories:[]});
await loader.reload();
const loaded=loader.getExtensions();
assert.deepEqual(loaded.errors,[]);
assert.deepEqual(loaded.warnings,[]);
assert.equal(loaded.extensions.filter(e=>e.commands.has("agy-doctor")).length,1);
assert.equal(loaded.extensions.filter(e=>e.commands.has("agy-login")).length,1);
const agy=loaded.runtime.pendingProviderRegistrations;
assert.deepEqual(agy.map(p=>p.name),normalize?["pi-agy-tether"]:[]);
if (normalize) {
  assert(agy[0].config.models.length>0 && agy[0].config.models.every(m=>!m.input.includes("image")));
  assert.equal(loaded.extensions.filter(e=>e.commands.has("agy-cli")).length,1);
}
assert(!loaded.extensions.some(e=>e.tools.has("agy_generate_image")));
assert(!fs.existsSync(marker) && !fs.existsSync(data));
console.log("PASS installed Pi tether ("+mode+" CLI): no startup spawn, credentials, or data creation");
