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
- Gemini integration is fully implemented and deployed in both edge functions; only missing piece is the user-set `GEMINI_API_KEY` secret:
  - Text function: Gemini handles claim extraction (up to 8 verifiable statements) and verdicts, reasoning over independently retrieved DuckDuckGo/Crossref sources; structured output restricted to provided evidence; explanations cite source numbers for traceability.
  - Media function: Gemini writes interpretive summary of forensic findings; upgraded to current Gemini model and given prompt-injection protections, then redeployed.
  - Both functions include prompt-injection defenses (treat content as data, ignore embedded instructions) and automatic fallback to the heuristic engine if Gemini fails/unreachable.
- Gemini activates instantly when the secret is set — no redeploy needed.
- Security hardening is complete and verified:
  - SSRF protection in outbound URL fetching (scheme checks, private-range blocking incl. IPv4-mapped hex bypass, DNS rebinding defense, redirect re-validation ≤3 hops, timeouts, size caps).
  - Rate limiting via client-invisible `rate_limits` table (verify 10/15 min, media 6/15 min; 429 + Retry-After).
  - CORS origin allowlist via `ALLOWED_ORIGINS` secret (no wildcard).
  - DB grants locked; safe ownership-checked functions for frontend "mark report failed" flow; RLS not weakened.
  - Server-side input validation; generic 500 errors to clients.
- SSRF validated with 24 unit tests; grants/CORS/rate-limit verified against live database.

## Open questions & assumptions

- User must add `GEMINI_API_KEY` via database Secrets (aistudio.google.com/apikey); heuristic fallback runs until then.
- Live end-to-end smoke test still needed once the key is set (sandbox has no outbound network): guest + logged-in fact-check against deployed functions.
- Production domain must be added to `ALLOWED_ORIGINS` secret at deploy time.
- Background image filename/public path still needs confirmation; neon aesthetic's extent into components is unconfirmed.
- Video frame extraction / reverse image search require external services — out of scope, deferred.
- Verification report format and claim-extraction UI details not yet specified.