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
- Security hardening is complete and verified:
  - SSRF protection in outbound URL fetching: HTTP/HTTPS only; blocks private/link-local/CGNAT/multicast/IPv6 loopback ranges incl. IPv4-mapped hex bypass; DNS rebinding defense; manual redirect re-validation (max 3 hops); 12–30s timeouts; 2MB page / 60MB media size caps.
  - Rate limiting via client-invisible `rate_limits` table; verify 10 req/15 min, media 6 req/15 min; 429 + Retry-After; keyed on server-verified identity or hashed IP.
  - CORS switched from wildcard to origin allowlist; production domains configurable via `ALLOWED_ORIGINS` secret.
  - DB grants locked: clients cannot write sensitive fields (status, error_message, overall_confidence, final_classification, etc.); `handle_new_user` not callable by users; safe ownership-checked functions added for frontend "mark report failed" flow; RLS not weakened.
  - Input validation server-side (UUID, lengths, media MIME/size); generic 500 errors, no stack traces to clients.
- Gemini-powered claim extraction and verdicts implemented; reasons over independently retrieved DuckDuckGo/Crossref sources with citations; heuristic fallback when `GEMINI_API_KEY` secret is absent.
- SSRF validated with 24 unit tests; grants/CORS/rate-limit verified against live database.

## Open questions & assumptions

- Live end-to-end smoke test still needed (sandbox has no outbound network): submit a fact-check as guest and logged in against deployed functions.
- `GEMINI_API_KEY` secret must be set to enable AI reasoning; heuristic fallback in place until then.
- Production domain must be added to `ALLOWED_ORIGINS` secret at deploy time.
- Background image filename/public path still needs confirmation; neon aesthetic's extent into components is unconfirmed.
- Video frame extraction / reverse image search require external services — out of scope, deferred.
- Verification report format and claim-extraction UI details not yet specified.