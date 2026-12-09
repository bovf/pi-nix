// Real installed packages in a disposable Nix-sandbox HOME; never call a model or /btw.
import assert from "node:assert/strict";
import { readFile, readdir } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
const [core,todo,existingBtw,rpivBtw,ask,changelog,handoff] = process.argv.slice(2);
const {DefaultResourceLoader,SettingsManager,SessionManager} = await import(pathToFileURL(core+"/lib/pi/node_modules/@earendil-works/pi-coding-agent/dist/index.js"));
async function load(packages) {
  const loader = new DefaultResourceLoader({cwd:process.cwd(), agentDir:join(process.env.HOME,".pi/agent"),settingsManager:SettingsManager.inMemory({packages}), noContextFiles:true});
  await loader.reload();
  const result = loader.getExtensions();
  assert.deepEqual(result.errors,[]); assert.deepEqual(result.warnings,[]);
  const {skills, diagnostics} = loader.getSkills(); assert.deepEqual(diagnostics,[]);
  return {...result,skills};
}
const regular = await load([todo, existingBtw]);
assert.equal(regular.extensions.length, 2);
assert.deepEqual(regular.skills,[]);
const task = regular.extensions.find(e=>e.tools.has("todo"));
assert.deepEqual([...task.tools.keys()],["todo"]);
assert.deepEqual([...task.commands.keys()],["todos"]);
assert.equal(regular.extensions.filter(e=>e.commands.has("btw")).length,1);
assert.deepEqual(await readdir(join(todo,"node_modules/@juicesharp")),["rpiv-config"]);
const ctx={hasUI:false,sessionManager:SessionManager.inMemory(process.cwd())};
regular.runtime.appendEntry=(type,data)=>ctx.sessionManager.appendCustomEntry(type,data);
const lifecycle = async name=>{for(const h of task.handlers.get(name)) await h({type:name},ctx);};
const call=async params=>(await task.tools.get("todo").definition.execute("fixture",params,undefined,undefined,ctx)).details;
await lifecycle("session_start");
const created=await call({action:"create",subject:"Verify the release"});
assert.equal(created.tasks[0].status,"pending");
await call({action:"update",id:created.tasks[0].id,status:"in_progress",activeForm:"Verifying the release"});
await call({action:"update",id:created.tasks[0].id,status:"completed"});
await lifecycle("session_shutdown");
await lifecycle("session_start");
assert.equal((await call({action:"list"})).tasks[0].status,"completed");
await lifecycle("session_shutdown");
// Alternative /btw is tested alone, never co-registered with the selected provider.
const alt=await load([rpivBtw]); assert.deepEqual([...alt.extensions[0].commands.keys()],["btw"]);
const questionnaire=await load([ask]);assert(questionnaire.extensions[0].tools.has("ask_user_question"));
for(const [pkg,name] of [[changelog,"rpiv-changelog"],[handoff,"rpiv-create-handoff"]]) {
  const one=await load([pkg]);assert.deepEqual(one.extensions,[]);assert.deepEqual(one.skills.map(s=>s.name),[name]);
  assert.equal(one.skills[0].disableModelInvocation,true);
  const md=await readFile(one.skills[0].filePath,"utf8");assert(!md.includes("```!") && !md.includes("_shared/"));
  assert((await readdir(join(pkg,"skills",name,"helpers"))).length>0);
}
console.log("PASS independent RPIV selections, Todo mutation/replay, one /btw owner, two explicit skills; no voice or provider calls");
