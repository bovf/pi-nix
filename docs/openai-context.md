# Reviewed OpenAI subscription context limits

`pi-coding-agent.openaiCodexContextWindows` exports the reviewed map in
[`openai-codex-context.json`](../overlays/pi-coding-agent/openai-codex-context.json).
It is packaging metadata, not a changed core catalog or custom provider.
`badwater-ai` consumes it only when `badwater.ai.pi.openai.maxContext = true`.

Original limit-source audit: 2026-10-13. GPT6.2 Astra/Sol rechecked 2026-11-19;
GPT-6.3 Astra verified against its official model card on 2026-12-12. The reviewed
map now has twelve entries: eleven high-context models plus retired Spark at its
unchanged limit. The eleven official model specification cards declare 1,050,000
total context (922,000 max input) and 128,000 maximum output tokens:

| Model | Maximum context | Official specification |
| --- | ---: | --- |
| GPT-5.5 | 1,050,000 | [GPT-5.5](https://developers.openai.com/api/docs/models/gpt-5.5) |
| GPT-5.6 Luna | 1,050,000 | [GPT-5.6 Luna](https://developers.openai.com/api/docs/models/gpt-5.6-luna) |
| GPT-5.6 Sol | 1,050,000 | [GPT-5.6 Sol](https://developers.openai.com/api/docs/models/gpt-5.6-sol) |
| GPT-5.6 Terra | 1,050,000 | [GPT-5.6 Terra](https://developers.openai.com/api/docs/models/gpt-5.6-terra) |
| GPT-6 Astra | 1,050,000 | [GPT-6 Astra](https://developers.openai.com/api/docs/models/gpt-6-astra) |
| GPT-6 Luna | 1,050,000 | [GPT-6 Luna](https://developers.openai.com/api/docs/models/gpt-6-luna) |
| GPT-6 Sol | 1,050,000 | [GPT-6 Sol](https://developers.openai.com/api/docs/models/gpt-6-sol) |
| GPT-6.1 Sol | 1,050,000 | [GPT-6.1 Sol](https://developers.openai.com/api/docs/models/gpt-6.1-sol) |
| GPT-6.2 Astra | 1,050,000 | [GPT-6.2 Astra](https://developers.openai.com/api/docs/models/gpt-6.2-astra) |
| GPT-6.2 Sol | 1,050,000 | [GPT-6.2 Sol](https://developers.openai.com/api/docs/models/gpt-6.2-sol) |
| GPT-6.3 Astra | 1,050,000 | [GPT-6.3 Astra](https://developers.openai.com/api/docs/models/gpt-6.3-astra) |
| GPT-5.3 Codex Spark (retired) | 128,000, unchanged catalog metadata | [Retirement](https://developers.openai.com/codex/models#deprecated-codex-models) |

Spark retired September 14, 2026; its continued presence in Pi's catalog is not
subscription availability. Its API model page returned 404 and announcement
fetch returned 403 during the audit, so 128k is retained catalog metadata, not a
newly verified active-model entitlement. GPT-5.5 is announced to retire from
Codex ChatGPT sign-in October 14, 2026. See [current Codex models](https://developers.openai.com/codex/models).
No override adds missing models or revives retired ones.

Pi 1.7.0's official release-pinned typed model catalog is
[sha256-2f6cbe020a6095e2cd6279b360702a5710daccd35a7d105e74f8bedacb503754](https://pi.dev/api/models/revisions/sha256-2f6cbe020a6095e2cd6279b360702a5710daccd35a7d105e74f8bedacb503754?types=chat,image,classifier).
It has ten Codex chat IDs: the three GPT5.6 variants, GPT6 Astra/Luna/Sol,
GPT6.1 Sol/Terra and GPT6.2 Astra/Sol. Spark is absent on both routes; GPT5.5 is
API-only. Overrides cannot revive either absence. The configured GPT6.1 Sol
remains on both routes. Catalog presence is not active-account entitlement.

GPT6.1 Terra is now in the stable release. Its packaged API route declares
272,000 context tokens and Codex declares 500,000. Both retain those release-owned
limits and ordinary compaction; Terra is deliberately outside the unchanged
1M override map. Its presence does not change the configured model,
account availability or backend entitlement. Never hydrate a different catalog
or inflate an unreviewed model merely to make a test pass.

## GPT6.2 live-catalog opt-in

The Pi 1.5.2 release predates these IDs; Pi 1.6.1 and 1.7.0 bundle both. The
pinned 1.7.0 catalog declares 272k for both API models and Codex Astra, and 500k
for Codex Sol. Healthcare-suffixed API entries do not inherit these overrides. Keep the source-reviewed opt-in, not the smaller defaults.

Both API model cards specify 1,050,000 total context, 922,000 maximum input and
128,000 maximum output. The [official Codex model guide](https://developers.openai.com/codex/models)
explicitly permits opting both into longer context (up to 1M) instead of the
272k/500k defaults. The opt-in policy now supplies the precise model-card total
1,050,000 for both IDs under the two existing OpenAI aliases. Its 150,000-token
reserve starts compaction around 900,000, below the documented API input ceiling.
This is client budgeting metadata, not a tested account/backend entitlement.

Only existing discovered chat models are modified. The release catalog, provider
lists, credentials, API routes/pricing/tiers, output limits and classifier metadata
stay untouched. Cache refreshes must reapply the configured override rather than
swap back to a default. `tests/fixtures/gpt62-catalog.json` records only the four
public model definitions and their Last-Modified/source metadata, not auth or a
replacement production catalog. Missing IDs remain missing until Pi discovers
them normally. No `gpt-6.2-terra`, Pro or unrelated provider limit is guessed.

The reviewed chat IDs are overridden where present under current `openai` and
legacy `openai-codex`, without replacing model lists, OAuth, APIs, URLs, price
tiers, output limits, image capabilities or classifier models. The switch does not
choose an authentication method, grant server access or increase plan quotas.
A local 1.05M declaration is not proof that an account accepts a 1M request.
Larger prompts can consume more allowance and increase latency.

## Regression

```sh
nix build .#checks.x86_64-linux.openai-context --no-link
```

The Nix sandbox uses private HOME/cwd, `PI_OFFLINE=1`, the actual packaged Pi
runtime, and native subagent preload/factory. Phase one checks the exact ten-ID
release subscription inventory, ten reviewed API IDs, retired absences and 21
pinned-catalog children. Phase two replays four reviewed records in a marked
synthetic newer FileModelsStore cache. Repeated refresh must retain 1.05M/150k
and preserve every other field; the marker proves it read the cache. Four more
native children inherit the result, for 25 total. Terra, retired IDs, default model,
classifiers, prices, APIs, output limits and other metadata remain unchanged.
All fetch/provider calls are forbidden; no live account/entitlement test occurs. Review/update the map and its
sources whenever the packaged subscription catalog changes; unknown future IDs
are not guessed. Non-native platforms are evaluation-only on a Linux host.
