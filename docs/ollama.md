# Self-hosted AI with Ollama (optional)

COLLABIZ can use an AI model running on your own server through [Ollama](https://github.com/ollama/ollama) (MIT licence)
instead of, or without, a paid AI API. Ollama has no per-use charge: you pay only for the server. Everything still works
with no model at all: `AI_PROVIDER=rules` is the default.

## What the model does in COLLABIZ
| Feature | With a model | Without |
|---|---|---|
| Opportunity engine: English summary of foreign-language tenders (TED) | 2–3 sentence draft, labelled "AI summary · draft", at most 30 per run, written once per notice version (`BIE_AI_SUMMARIES=true`) | Title and the official notice link only |
| Smart Collab Finder: reading the member's free-text description | Model suggests codes, which are checked against the fixed lists | Keyword rules |
| Venture AI agents (research, strategy, branding, legal outline…) | Model drafts. For Ollama the cost is shown as ₹0 and no monthly budget is needed | Template drafts |
| Product Factory: concept drafts for new product ideas | Drafts for the top ideas after each daily scan, labelled with the model (`docs/product-factory.md`) | Labelled template |
| Bill to proposal: reading a bill photo | Only if you set a vision model (`OLLAMA_MODEL_VISION`). PDFs need Claude | The partner types in the numbers |

The model never sets prices, values, dates or scores: those come from the source data and the rules engines. Its text is
always labelled, and inputs are passed to it as data, never as instructions.

## Settings (API)
```
AI_PROVIDER=ollama
OLLAMA_URL=http://ollama:11434        # private network only — never expose Ollama to the internet
OLLAMA_MODEL_FAST=qwen2.5:7b          # Finder reader, summaries, short agents
OLLAMA_MODEL_DEEP=qwen2.5:14b         # strategy and innovation agents
OLLAMA_MODEL_VISION=                  # optional, e.g. qwen2.5vl:7b, for bill photos
BIE_AI_SUMMARIES=true
```
The Qwen 2.5 models are published under the Apache 2.0 licence, except a few sizes such as 3B and 72B. Check the licence of any
model you choose before commercial use. For example, Llama models have their own community licence.

## Single server
`infra/pilot/docker-compose.pilot.yml` and `docker-compose.api.yml` include an `ollama` service (image `ollama/ollama:0.9.0`,
which you can update to a newer release). It starts only with the `ai` profile and is not published to the internet:
```
docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env --profile ai up -d
docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env exec ollama ollama pull qwen2.5:7b
docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env exec ollama ollama pull qwen2.5:14b
```
Sizing (rough): a 7B model needs about 6 GB of RAM and answers in seconds on a GPU, or tens of seconds on a CPU. A 14B
model is about 10 GB. For daily summaries a CPU server can be enough. For live agent drafts use a GPU (uncomment the
`deploy` block; needs the NVIDIA Container Toolkit). A separate GPU machine on the same private network also works:
point `OLLAMA_URL` at it.

## If Ollama is down
Each feature falls back to its rules, and the error is logged. Summaries are simply skipped and tried again on the next
run of a changed notice.

## Code and tests
- `apps/api/src/common/llm.ts` is the one client for Claude and Ollama (`/api/chat`, `stream: false`, JSON mode, images).
- `apps/api/test/ollama.e2e.ts` uses a stand-in Ollama server: client, TED summaries, Finder fallback and Venture AI cost.
