# Project memory

## Product intent & audience

- "TruthLayer" — full-stack app for automated fact-checking and claim verification.
- Users submit text, URLs, or documents; system extracts factual claims, retrieves evidence independently, and generates verification reports with cited sources.
- Supports text and media analysis; guest and logged-in usage paths exist.
- Audience likely includes researchers, journalists, and fact-checkers.

## Brand personality & voice

- Authoritative, tech-forward; conveys trust, rigor, and AI-driven intelligence.
- Production-grade polish — not generic or cookie-cutter (per `.bolt/prompt` global instructions, not restated here).

## Visual design & UX direction

- Dark theme with neon accents; neon AI verification artwork background with strong dark overlay for readability.
- Blue glow retained as fallback visual if the background image asset is unavailable.
- Vite + React, Tailwind CSS, React hooks, Lucide React icons; `@/` alias maps to `src/`.

## Decisions, constraints & rationale

- Stack: Vite/React frontend; Supabase-style database with RLS; two deployed edge functions.
- Gemini integration fully implemented in both edge functions; both use **`gemini-2.0-flash`** (single constant in verify, hardcoded in media-analyze fetch URL; no stale model names).
  - Text function: claim extraction (up to 8 claims) and verdicts over DuckDuckGo/Crossref evidence with numbered-source citations.
  - Media function: interpretive summary of forensic findings.
  - Both include prompt-injection defenses and silent fallback to the heuristic engine on Gemini failure (fallback is by design and stays).
- Read-only diagnostic (no code changes) completed and verified:
  - `GEMINI_API_KEY` secret confirmed present in the secrets list; secrets tooling exposes names only, never values.
  - Key is read only server-side at call time; never sent to client, logged, or stored. Error paths return generic codes (e.g. `upstream_http_500`) and omit key-bearing URLs.
  - Deployed copies match on-disk code (no pending changes).
  - Live request could NOT be executed: sandbox has no outbound network and no tool returns the live function URL or anon key; assistant declined to guess the URL.
- Known implication: because Gemini failures are silent (fallback triggers), only a live test can distinguish Gemini output from heuristic output.
- Live-test signal for the user: report summary saying "extracted with AI reasoning" = Gemini working; "extracted heuristically" = Gemini failed/unreachable (likely invalid/restricted/quota-exhausted key).
- Security hardening previously completed: SSRF protection in URL fetching (scheme checks, private-range blocking, DNS rebinding defense, redirect re-validation ≤3 hops, timeouts, size caps); rate limiting via client-invisible `rate_limits` table (verify 10/15 min, media 6/15 min, 429 + Retry-After); CORS allowlist via `ALLOWED_ORIGINS` secret; locked DB grants with ownership-checked functions; server-side input validation; generic 500s.

## Open questions & assumptions

- Live end-to-end smoke test still outstanding: user must run one fact-check through the running app (sandbox cannot reach deployed functions); this alone closes the Gemini-vs-fallback question.
- If the live test falls back to heuristics, first suspect is an invalid, restricted, or quota-exhausted API key in the secret.
- Production domain must be added to `ALLOWED_ORIGINS` secret at deploy time.
- Background image filename/public path unconfirmed; extent of neon aesthetic into components unconfirmed.
- Video frame extraction / reverse image search require external services — out of scope, deferred.
- Verification report format and claim-extraction UI details not yet specified.