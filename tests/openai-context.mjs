// Installed Pi metadata/SDK/native-child acceptance only: never prompt or call a provider.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const [core, subagents, limitsPath, fixturePath, child] = process.argv.slice(2);
assert(core && subagents && limitsPath && fixturePath);
assert.equal(process.env.PI_OFFLINE, "1", "run only in an isolated, offline fixture");
const root = `${core}/lib/pi/node_modules/@earendil-works/pi-coding-agent`;
const pi = await import(pathToFileURL(`${root}/dist/index.js`));
const { AuthStorage } = await import(pathToFileURL(`${root}/dist/core/auth-storage.js`));
const limits = JSON.parse(await readFile(limitsPath, "utf8"));
const providers = ["openai", "openai-codex"];
// Pi 1.6.1 drops Spark from both routes; GPT-5.5 remains API-only.
const absent = {openai: ["gpt-5.3-codex-spark"], "openai-codex": ["gpt-5.3-codex-spark", "gpt-5.5"]};
const newReviewedIds = ["gpt-6.2-astra", "gpt-6.2-sol"];
const reviewedSubscriptionIds = [
  "gpt-5.6-luna", "gpt-5.6-sol", "gpt-5.6-terra",
  "gpt-6-astra", "gpt-6-luna", "gpt-6-sol", "gpt-6.1-sol", ...newReviewedIds,
  "gpt-6.3-astra",
];
// Retain release-owned defaults for models outside the reviewed 1M map.
const catalogOnlyLimits = {openai: {"gpt-6.1-terra": 272000}, "openai-codex": {"gpt-6.1-terra": 500000}};
const activeSubscriptionIds = [...reviewedSubscriptionIds, ...Object.keys(catalogOnlyLimits["openai-codex"])].sort();
const expectedReviewedModels = {
  openai: ["gpt-5.5", ...reviewedSubscriptionIds],
  "openai-codex": reviewedSubscriptionIds,
};
// GPT6.2 is in this pinned release. Still exercise a later cache overlay
// independently, without hydrating a different catalog into the core.
const fixture = JSON.parse(await readFile(fixturePath, "utf8"));
assert.equal(fixture.source, "https://pi.dev/api/models?types=chat,image,classifier");
for (const provider of providers) {
  assert.deepEqual(fixture.models[provider].map(m => m.id).sort(), newReviewedIds);
  assert(fixture.models[provider].every(m => m.provider === provider && m.type === "chat"));
}
const childModels = Object.fromEntries(providers.map(provider => [provider, child === "gpt62" ? newReviewedIds : [...expectedReviewedModels[provider], ...Object.keys(catalogOnlyLimits[provider])]]));
const expectedCounts = { openai: 11, "openai-codex": 10 };
const expectedChildren = child === "gpt62" ? 4 : 23;
assert.deepEqual(Object.keys(limits).sort(), [...absent["openai-codex"], ...reviewedSubscriptionIds].sort());
const agentDir = join(process.env.HOME, ".pi/agent");
let networkCalls = 0;
globalThis.fetch = () => { networkCalls++; throw new Error("provider/network calls forbidden"); };
const checkModel = (model) => {
  assert.equal(model.contextWindow, limits[model.id] ?? catalogOnlyLimits[model.provider][model.id], `${model.provider}/${model.id}`);
};

if (child) {
  const { createDefaultChildSessionFactory } = await import(pathToFileURL(`${subagents}/src/runs/shared/child-session.js`));
  const factory = createDefaultChildSessionFactory();
  const errors = [];
  let started = 0;
  let stopped = 0;
  try {
    for (const provider of providers) for (const id of childModels[provider]) {
      const session = await factory.create({
        cwd: process.cwd(), storage: { kind: "memory" }, model: `${provider}/${id}`,
        ambientExtensions: false, extensionPaths: [], noSkills: true, noContextFiles: true,
        tools: [], runtime: {},
        hooks: [{ name: "context-check", factory(api) {
          api.on("session_start", (_event, ctx) => {
            assert.equal(ctx.model.provider, provider);
            assert.equal(ctx.model.id, id);
            checkModel(ctx.model);
            started++;
          });
          api.on("session_shutdown", () => { stopped++; });
        } }],
        onExtensionError: (error) => errors.push(error),
      });
      assert(session.sessionId);
      await session.dispose();
    }
  } finally {
    await factory.dispose();
  }
  assert.equal(started, expectedChildren);
  assert.equal(stopped, started);
  assert.deepEqual(errors, []);
  assert.equal(networkCalls, 0);
  console.log(`PASS ${started} installed native children inherit context metadata; zero prompts/network calls`);
} else {
  await mkdir(agentDir, { recursive: true });
  const modelsPath = join(agentDir, "models.json");
  const settingsPath = join(agentDir, "settings.json");
  const baseline = await pi.ModelRuntime.create({ modelsPath: null, credentials: AuthStorage.inMemory() });
  const catalogIds = baseline.getModels("openai-codex").map(m => m.id).sort();
  assert.deepEqual(catalogIds, activeSubscriptionIds, "review the exact active subscription inventory on catalog changes");
  for (const provider of providers) {
    const reviewedIds = baseline.getModels(provider).filter(m => m.id in limits).map(m => m.id).sort();
    assert.deepEqual(reviewedIds, [...expectedReviewedModels[provider]].sort(), provider);
    assert.equal(reviewedIds.length, expectedCounts[provider], provider);
    assert(baseline.getModel(provider, "gpt-6.1-sol"), `${provider}: selected default must remain available`);
    for (const [id, contextWindow] of Object.entries(catalogOnlyLimits[provider])) assert.equal(baseline.getModel(provider, id).contextWindow, contextWindow, `${provider}/${id}: pinned catalog limit`);
  }
  for (const provider of providers) for (const id of absent[provider]) assert.equal(baseline.getModel(provider, id), undefined);
  for (const provider of providers) for (const {id, contextWindow} of fixture.models[provider]) {
    assert.equal(baseline.getModel(provider, id).contextWindow, contextWindow, `${provider}/${id}: pinned default`);
  }
  assert.equal(limits["gpt-5.3-codex-spark"], 128000, "retired Spark must not be inflated");
  for (const [id, limit] of Object.entries(limits)) {
    assert(Number.isSafeInteger(limit) && limit > 0, id);
    if (id !== "gpt-5.3-codex-spark") assert.equal(limit, 1050000);
  }
  const modelOverrides = Object.fromEntries(Object.entries(limits).map(([id, contextWindow]) => [id, { contextWindow }]));
  const declaration = { providers: Object.fromEntries(providers.map(p => [p, { modelOverrides }])) };
  await writeFile(modelsPath, JSON.stringify(declaration));
  const compactionOverrides = Object.fromEntries(providers.flatMap(p => Object.entries(limits).filter(([, n]) => n > 272000).map(([id]) => [`${p}/${id}`, { reserveTokens: 150000 }])));
  await writeFile(settingsPath, JSON.stringify({ theme: "dark", compaction: { enabled: true, reserveTokens: 32000, keepRecentTokens: 60000, modelOverrides: compactionOverrides } }));
  const runtime = await pi.ModelRuntime.create({ modelsPath, credentials: AuthStorage.inMemory() });
  const identities = models => models.map(m => `${m.type ?? "chat"}/${m.provider}/${m.id}`).sort();
  assert.deepEqual(identities(runtime.getAllModels()), identities(baseline.getAllModels()), "overrides must not add or remove models");
  for (const provider of providers) for (const id of absent[provider]) assert.equal(runtime.getModel(provider, id), undefined, "overrides must not invent or revive absent models");
  for (const old of baseline.getAllModels()) {
    const current = runtime.getModelOfType(old.type ?? "chat", old.provider, old.id);
    const expected = (old.type ?? "chat") === "chat" && providers.includes(old.provider) && old.id in limits ? { ...old, contextWindow: limits[old.id] } : old;
    assert.deepEqual(JSON.parse(JSON.stringify(current)), JSON.parse(JSON.stringify(expected)), `only reviewed chat context may change: ${old.provider}/${old.id}`);
  }
  await runtime.refresh({ allowNetwork: false });
  const settings = pi.SettingsManager.create(process.cwd(), agentDir, { projectTrusted: false });
  for (const provider of providers) for (const id of expectedReviewedModels[provider]) {
    const limit = limits[id];
    const model = runtime.getModel(provider, id);
    checkModel(model);
    const resolved = settings.getCompactionSettings(model);
    assert.equal(resolved.enabled, true);
    assert.equal(resolved.keepRecentTokens, 60000);
    assert.equal(resolved.reserveTokens, limit > 272000 ? 150000 : 32000);
    assert.equal(limit - resolved.reserveTokens, limit > 272000 ? 900000 : 96000);
  }
  for (const provider of providers) for (const [id, contextWindow] of Object.entries(catalogOnlyLimits[provider])) {
    const model = runtime.getModel(provider, id); checkModel(model);
    assert.equal(model.contextWindow, contextWindow, 'new catalog models must not inherit unreviewed context overrides');
    assert.equal(settings.getCompactionSettings(model).reserveTokens, 32000, 'new catalog models retain ordinary compaction');
  }
  const model = runtime.getModel("openai", "gpt-6.1-sol");
  const loader = new pi.DefaultResourceLoader({ cwd: process.cwd(), agentDir, settingsManager: settings, noExtensions: true, noSkills: true, noContextFiles: true, noPromptTemplates: true, noThemes: true });
  await loader.reload();
  const { session } = await pi.createAgentSession({ model, modelRuntime: runtime, settingsManager: settings, resourceLoader: loader, sessionManager: pi.SessionManager.inMemory(), noTools: true });
  checkModel(session.model);
  assert.equal(session.model.provider, "openai");
  assert.equal(session.model.id, "gpt-6.1-sol");
  assert.equal(session.messages.length, 0);
  session.dispose();
  const { resolveHostPeerAliases } = await import(pathToFileURL(`${subagents}/src/runs/background/runner-aliases.js`));
  const aliases = resolveHostPeerAliases(root);
  assert.deepEqual(aliases.missing, []);
  const runChildren = (mode) => {
    const result = spawnSync(process.execPath, ["--import", pathToFileURL(`${subagents}/runner-peer-preload.mjs`).href, fileURLToPath(import.meta.url), core, subagents, limitsPath, fixturePath, mode], {
      env: { ...process.env, PI_CODING_AGENT_DIR: agentDir, PI_PACKAGE_DIR: root, PI_SUBAGENTS_PI_CODING_AGENT_PACKAGE_ROOT: root, PI_ASYNC_NATIVE_RUNNER: "1", JITI_ALIAS: JSON.stringify(aliases.aliases) },
      encoding: "utf8", timeout: 60000,
    });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr + result.stdout);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
  };
  runChildren("pinned");

  // Simulate the real public-catalog cache path entirely offline, in this
  // fixture HOME. The four definitions are recorded public metadata, not auth
  // or a replacement release-owned catalog/provider list.
  const { FileModelsStore } = await import(pathToFileURL(`${root}/dist/core/models-store.js`));
  const store = new FileModelsStore(join(agentDir, "models-store.json"));
  assert(Number.isFinite(Date.parse(fixture.lastModified)));
  const { getBuiltinModelDataGeneratedAt } = await import(pathToFileURL(`${root}/../pi-ai/dist/providers/all.js`));
  const lastModified = getBuiltinModelDataGeneratedAt() + 1000;
  assert(Number.isFinite(lastModified));
  // Mark the synthetic newer cache so this cannot pass by reading only the baseline.
  const cacheModels = Object.fromEntries(providers.map(provider => [provider, fixture.models[provider].map(model => ({...model, name: `${model.name} (cache fixture)`}))]));
  for (const provider of providers) {
    await store.write(provider, { models: cacheModels[provider], lastModified, checkedAt: Date.now() });
  }
  const cachedBaseline = await pi.ModelRuntime.create({ modelsPath: null, modelsStore: store, credentials: AuthStorage.inMemory() });
  await runtime.refresh({ allowNetwork: false });
  assert.deepEqual(identities(runtime.getAllModels()), identities(cachedBaseline.getAllModels()));
  for (const old of cachedBaseline.getAllModels()) {
    const current = runtime.getModelOfType(old.type ?? "chat", old.provider, old.id);
    const expected = (old.type ?? "chat") === "chat" && providers.includes(old.provider) && old.id in limits ? { ...old, contextWindow: limits[old.id] } : old;
    assert.deepEqual(JSON.parse(JSON.stringify(current)), JSON.parse(JSON.stringify(expected)), `only reviewed context may change after cache refresh: ${old.provider}/${old.id}`);
  }
  for (const provider of providers) for (const id of newReviewedIds) {
    const source = cacheModels[provider].find(m => m.id === id);
    assert.equal(cachedBaseline.getModel(provider, id).contextWindow, source.contextWindow);
    const current = runtime.getModel(provider, id);
    assert(current, `${provider}/${id}: cache must make the real model discoverable`);
    assert.equal(current.contextWindow, 1050000);
    assert.deepEqual(JSON.parse(JSON.stringify(current)), { ...source, contextWindow: 1050000 });
    const compaction = settings.getCompactionSettings(current);
    assert.equal(compaction.reserveTokens, 150000);
    assert.equal(current.contextWindow - compaction.reserveTokens, 900000);
    assert.equal(compaction.keepRecentTokens, 60000);
  }
  // Refresh again: a catalog update must not swap the model back to its default.
  await runtime.refresh({ allowNetwork: false, providers });
  for (const provider of providers) for (const id of newReviewedIds) checkModel(runtime.getModel(provider, id));
  runChildren("gpt62");
  assert.equal(networkCalls, 0);
  console.log(`PASS exact ${catalogIds.length}-ID release subscription catalog and ${expectedChildren} pinned-model children; four refreshed GPT6.2 pairs and four more native children at 1.05M/150k reserve; metadata/Terra/Astra-6.3/retired IDs held; zero provider calls, no live entitlement claim`);
}
