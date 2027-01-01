# HTTP client & cookie handling for scraping on Android (Flutter)

## Recommendation (Phase 1)

Use **dio + cookie_jar (PersistCookieJar)** for all Phase-1 (non-challenge) sites, with a browser-like User-Agent/Accept header interceptor and persistent cookie storage under app documents. Defer `webview_flutter` to Phase 2 for Cloudflare challenge (Turnstile) pages.

## Why

- Phase-1 targets (Royal Road, AO3, Scribble Hub, NovelFull, FreeWebNovel) are all served behind Cloudflare's CDN and set `__cf_bm`/`_cfuvid` (and Royal Road sets an ASP.NET antiforgery cookie). Echoing these cookies back is required; manual parsing with `package:http` is error-prone, especially across redirects.
- AO3 additionally needs a session cookie + CSRF token for restricted works; persisting cookies avoids re-login.
- dio interceptors give UA/header injection, 429 backoff, and logging in one chain.

## Evaluation

### dio + cookie_jar

- Pros: automatic Set-Cookie parsing/storage; PersistCookieJar persists to files (survives restarts); interceptor chain; documented redirect cookie handling.
- Cons: adds dio, cookie_jar, dio_cookie_manager deps; slightly heavier.
- Verdict: best fit for Phase 1.

### http + manual cookies

- Pros: already in pubspec (`^1.2.2`); minimal; fine for one-shot GETs.
- Cons: no cookie jar; must parse `Set-Cookie`, store (e.g. SharedPreferences), inject `Cookie` header manually; redirect cookie propagation manual; no interceptors.
- Verdict: acceptable for trivial fetches, but not for sessioned sites; keep as fallback.

### webview_flutter (Cloudflare)

- Pros: renders JS challenge, obtains `cf_clearance`; can sync cookies to jar.
- Cons: requires UI/context, heavy, slow, Android/iOS only; overkill for non-challenge sites.
- Verdict: Phase 2 only, behind a detector (HTTP 403 + "Just a moment" / `cf-mitigated`).

## Phase 1 implementation notes

- Add deps: `dio ^5`, `cookie_jar ^4`, `dio_cookie_manager ^3` (path_provider already present).
- PersistCookieJar with FileStorage under `getApplicationDocumentsDirectory()/.cookies/`.
- Interceptor order: CommonHeaders (Chrome mobile UA) -> CookieManager -> RateLimit (429) -> logging.
- Normal GETs follow redirects; for cookie-setting redirects, follow manually per dio_cookie_manager docs.
- Detect challenge: if response contains "Just a moment" or status 403 with cf-mitigated, route to Phase 2 WebView bypass.

## Per-site cookie notes

- Royal Road: `.AspNetCore.Antiforgery.*` (HttpOnly, SameSite=Lax) set on first GET; required for POST/actions; GET chapters work anonymously.
- AO3: `__cf_bm`, `_cfuvid` (Cloudflare) plus Rails session for logged-in users; CSRF token from meta tag for POSTs.
- Scribble Hub / NovelFull / FreeWebNovel: Cloudflare CDN cookies only; no login needed for reading.

## Sources

1. dio_cookie_manager 3.5.1 README — pub.dev: https://pub.dev/packages/dio_cookie_manager
2. cookie_jar — GitHub (flutterchina/cookie_jar): https://github.com/flutterchina/cookie_jar
3. cloudflare_bypass Flutter package — GitHub: https://github.com/lkrjangid1/cloudflare_bypass
4. Stack Overflow — "How do I make an http request using cookies on flutter?": https://stackoverflow.com/questions/52241089/how-do-i-make-an-http-request-using-cookies-on-flutter
5. Royal Road live response headers (cf-cache-status, antiforgery set-cookie) — observed 2027-01-01.
6. AO3 live response headers (__cf_bm, _cfuvid) — observed 2027-01-01.
7. This repo's pubspec.yaml (http ^1.2.2) — current dependency baseline.
