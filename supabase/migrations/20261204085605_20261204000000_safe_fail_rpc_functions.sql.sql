/*
# Safe failure-marking RPC functions for report/investigation owners

## Purpose
The column-grants hardening migration removed the client's ability to
write `status`, `error_message`, and `completed_at` directly (to prevent
clients from faking "completed" results or tampering with processing
state). However, the frontend legitimately needs to mark its OWN report
or investigation as failed when the edge-function call cannot be reached
(network error). Previously this was done via a direct UPDATE.

This migration adds two small SECURITY DEFINER functions that ONLY mark a
record failed. They cannot be used to fake completion, change ownership,
or touch other users' rows:

- `fail_verification_report(p_report_id uuid, p_message text)`
- `fail_media_investigation(p_investigation_id uuid, p_message text)`

## Ownership rules (enforced inside each function)
- Authenticated callers can only fail rows where user_id = auth.uid().
- Anonymous (guest) callers can only fail rows where is_guest = true AND
  user_id IS NULL.
- Everyone else gets no row updated (silent no-op), and the function
  returns void so no information leaks.

## Safety properties
- Sets ONLY status='failed', error_message (sanitized: first 500 chars,
  plain text), completed_at=now().
- Cannot set status to 'completed'/'processing'/'pending'.
- input is truncated to prevent oversized payloads.
- search_path pinned to '' + explicit public. prefix (definer-safe).
- EXECUTE granted only to anon + authenticated (revoked from PUBLIC).
  service_role does not need it (it writes directly).

## RLS
No RLS policies are changed. These functions are SECURITY DEFINER by
necessity (they write status columns clients can no longer touch) but
are strictly scoped as described above.
*/

CREATE OR REPLACE FUNCTION public.fail_verification_report(p_report_id uuid, p_message text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_msg text;
BEGIN
  v_msg := left(regexp_replace(COALESCE(p_message, 'Verification failed'), '[\r\n]+', ' ', 'g'), 500);

  UPDATE public.verification_reports
  SET status = 'failed',
      error_message = v_msg,
      completed_at = now()
  WHERE id = p_report_id
    AND (
      (auth.uid() IS NOT NULL AND user_id = auth.uid())
      OR (auth.uid() IS NULL AND is_guest = true AND user_id IS NULL)
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.fail_media_investigation(p_investigation_id uuid, p_message text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_msg text;
BEGIN
  v_msg := left(regexp_replace(COALESCE(p_message, 'Investigation failed'), '[\r\n]+', ' ', 'g'), 500);

  UPDATE public.media_investigations
  SET status = 'failed',
      error_message = v_msg,
      completed_at = now()
  WHERE id = p_investigation_id
    AND (
      (auth.uid() IS NOT NULL AND user_id = auth.uid())
      OR (auth.uid() IS NULL AND is_guest = true AND user_id IS NULL)
    );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.fail_verification_report(uuid, text) FROM PUBLIC, service_role;
REVOKE EXECUTE ON FUNCTION public.fail_media_investigation(uuid, text) FROM PUBLIC, service_role;
GRANT EXECUTE ON FUNCTION public.fail_verification_report(uuid, text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fail_media_investigation(uuid, text) TO anon, authenticated;