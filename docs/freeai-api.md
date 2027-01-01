# FreeAI API Research

Sources: https://www.freeai.com/api/v1 (official discovery), user-provided snippet, live probing.

## Endpoint (CORRECT — official)

- Base URL: `https://www.freeai.com/api/v1`
- Chat completions: `POST /chat/completions` (OpenAI-compatible)
- Models list: `GET /models` (requires auth)
- Auth: `Authorization: Bearer <token>` (REQUIRED — no anonymous access)

## Authentication

- Token format: API token from https://www.freeai.com/settings/api
- Header: `Authorization: Bearer <token>`
- Without token: 401 Unauthorized
- Device flow: POST /api/cli/device → user approves in browser → POST /api/cli/token

## Request (chat completions)

```json
{
  "model": "auto/coding:free",
  "messages": [{"role": "user", "content": "Translate to Arabic: Hello"}],
  "max_tokens": 256,
  "stream": false
}
```

## Response

```json
{
  "choices": [{"message": {"content": "مرحبا"}, "finish_reason": "stop"}]
}
```

- `choices[0].message.content`: the assistant reply (translation)

## Models

- `auto/chat:free`, `auto/coding:free`, `auto/reasoning:free`
- Full list: GET /models (auth required)

## Error codes

- 401: unauthenticated (missing/invalid token)
- 429: rate limit (respect Retry-After)
- 402: out of tokens

## Translation approach

Since there is no dedicated /translate endpoint on this API, translation is done via chat completions with a prompt:
"Translate the following text to <Language>. Output ONLY the translation."

## Verified against live API

- POST /chat/completions without auth → 401 Unauthorized ✓
- Discovery endpoint /api/v1 → returns service descriptor ✓
- verify body uses model "auto/chat:free" ✓
