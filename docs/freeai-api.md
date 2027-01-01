# Free.ai API Research

Sources: https://free.ai/docs/, https://free.ai/api/, live probing of https://api.free.ai/v1/translate/.

## Endpoint

- Base URL: `https://api.free.ai/v1`
- Translate: `POST /v1/translate/`
- Auth header: `Authorization: Bearer <sk-free-...>` (optional for free tier; works without key)

## Request schema (canonical)

```json
{
  "text": "Hello world",
  "target": "es"
}
```

- `text` (string, required): text to translate
- `target` (string, required): target language code (e.g. "es", "ar", "en", "fr")
- `source` (string, optional): source language code or "auto" (default "auto")
- Note: docs quickstart shows `target_lang`/`source_lang` but live API ignores those and uses `target`/`source`. Use `target`/`source`.

## Response schema

```json
{
  "translated_text": "Hola",
  "source": "auto",
  "target": "es"
}
```

- `translated_text` (string): translated text
- `source` (string): detected/source language
- `target` (string): target language
- `free_ai_usage` (object, in other endpoints): tokens_used, tokens_charged, source, model

## Authentication

- Key format: `sk-free-...` (from free.ai/account/?tab=api)
- Header: `Authorization: Bearer <key>` or `Authorization: <key>`
- Works without key (free tier, 30K tokens/day, 1,000 requests/month, 60 req/min)
- Invalid key: still works (free tier fallback)

## Rate limits & plans

| Plan | Tokens/day | Requests/month | Requests/min | Price |
|------|-----------|----------------|--------------|-------|
| Free | 30,000 | 1,000 | 60 | $0 |
| Basic | 250,000 | 10,000 | 120 | $5/mo |
| Pro | 1,250,000 | 100,000 | 300 | $19/mo |
| Business | 6,250,000 | 1,000,000 | 600 | $49/mo |

- Token packs: 200K/$5, 1M/$15, 5M/$40 (never expire)
- Translation model: MadLAD-400 (400+ languages), charges actual tokens used (input+output)
- Self-hosted models: 0 markup; external models: 1.5x markup

## Error codes

- 402: out of tokens (daily pool + balance empty). Returns upgrade URL + shortfall.
- 429: rate limit (monthly cap or tier restriction)
- 400: validation error
- 5xx: server error, retry with exponential backoff

## Models

- Translation uses MadLAD-400 (self-hosted, free within daily limits)
- No model parameter needed for /v1/translate/ (uses MadLAD-400 by default)
- Other models available via /v1/chat/ with model param (auto, auto-coding, auto-reasoning, etc.)

## Verified against live API

- `POST /v1/translate/` with `{"text":"Hello","target":"ar"}` → `{"translated_text":"مرحبا","source":"auto","target":"ar"}` ✓
- `POST /v1/translate/` with `{"text":"Hello","target_lang":"ar"}` → ignored target_lang, returned original text ✗ (use `target`)
- With fake key `sk-free-fake123` → still works (free tier)
- With `{"text":"Hello world","target":"ar","source":"en"}` → correct translation

## Recommendations for app

1. Keep using `target`/`source` (not `target_lang`/`source_lang`)
2. API key optional but recommended for higher limits
3. Chunk text to avoid token limits (current: 2000 chars default)
4. Handle 402/429/400/5xx with retry
5. Consider rate limit headers for adaptive throttling
