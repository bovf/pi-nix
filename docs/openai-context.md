# OpenAI subscription context limits

`pi-coding-agent.openaiCodexContextWindows` exports the reviewed map in `overlays/pi-coding-agent/openai-codex-context.json`. It is packaging metadata, not a patched core catalog or custom provider. `badwater-ai` applies it only when a home enables `badwater.ai.pi.openai.maxContext = true`.

## Reviewed entries

Eleven active models carry 1,050,000 total context (922,000 max input and 128,000 max output per OpenAI's model cards), paired with a 150,000-token compaction reserve in `badwater-ai` so compaction triggers near 900,000 tokens. Retired Spark keeps its unchanged 128,000 entry.

| Model | Context limit | Official reference |
| --- | ---: | --- |
| `gpt-5.5` | 1,050,000 | [GPT-5.5](https://developers.openai.com/api/docs/models/gpt-5.5) |
| `gpt-5.6-luna` | 1,050,000 | [GPT-5.6 Luna](https://developers.openai.com/api/docs/models/gpt-5.6-luna) |
| `gpt-5.6-sol` | 1,050,000 | [GPT-5.6 Sol](https://developers.openai.com/api/docs/models/gpt-5.6-sol) |
| `gpt-5.6-terra` | 1,050,000 | [GPT-5.6 Terra](https://developers.openai.com/api/docs/models/gpt-5.6-terra) |
| `gpt-6-astra` | 1,050,000 | [GPT-6 Astra](https://developers.openai.com/api/docs/models/gpt-6-astra) |
| `gpt-6-luna` | 1,050,000 | [GPT-6 Luna](https://developers.openai.com/api/docs/models/gpt-6-luna) |
| `gpt-6-sol` | 1,050,000 | [GPT-6 Sol](https://developers.openai.com/api/docs/models/gpt-6-sol) |
| `gpt-6.1-sol` | 1,050,000 | [GPT-6.1 Sol](https://developers.openai.com/api/docs/models/gpt-6.1-sol) |
| `gpt-6.2-astra` | 1,050,000 | [GPT-6.2 Astra](https://developers.openai.com/api/docs/models/gpt-6.2-astra) |
| `gpt-6.2-sol` | 1,050,000 | [GPT-6.2 Sol](https://developers.openai.com/api/docs/models/gpt-6.2-sol) |
| `gpt-6.3-astra` | 1,050,000 | [GPT-6.3 Astra](https://developers.openai.com/api/docs/models/gpt-6.3-astra) |
| `gpt-5.3-codex-spark` (retired) | 128,000 | [Deprecated Codex models](https://developers.openai.com/codex/models#deprecated-codex-models) |

Models outside this map (such as `gpt-6.1-terra`) keep Pi's release-owned context and compaction defaults. Overrides apply only to matching chat model IDs already discovered under `openai` and legacy `openai-codex`. They never invent missing models, revive retired entries, alter OAuth/API URLs/pricing/output limits, or grant server-side quota.

## Offline regression check

```sh
nix build .#checks.x86_64-linux.openai-context --no-link
```

The check runs inside the Nix sandbox with `PI_OFFLINE=1` against the packaged Pi runtime and native subagent loader. It verifies that all reviewed catalog entries inherit 1,050,000 context and 150,000 reserve across parent and child sessions, that synthetic `FileModelsStore` cache refreshes preserve the overrides, and that unrelated models, classifiers, prices, and output limits stay untouched. Review and update `openai-codex-context.json` whenever the packaged catalog adds new reviewed models.
