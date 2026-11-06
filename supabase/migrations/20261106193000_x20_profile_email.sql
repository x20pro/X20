-- ============================================================================
-- X20 — profile email + username sign-in (incremental update)
-- Run this file ONCE in: Supabase Dashboard → SQL Editor → New query → Run.
-- Project: kdsngkjyzirbzqcsudgt
--
-- ONLY needed if you already ran
--   20261106130000_create_x20_all_tables.sql
-- before this file existed. (It is also included at the end of that file,
-- so a fresh run of the consolidated file covers it. Safe to re-run.)
--
-- Why: Supabase Auth accounts are identified by a REAL email address —
-- a made-up address built from a username is rejected by Auth as invalid.
-- X20 therefore signs accounts up with a real email the owner typed, and
-- stores that email on the profile row next to the username, so the X20
-- login screen can accept EITHER the username or the email:
--
--   * x20_profiles.email — the account's real Supabase Auth email.
--   * x20_email_for_username(username) — security-definer lookup that
--     returns ONLY the email for one exact username (or NULL). If the
--     profile row has no email stored yet (e.g. a profile inserted by
--     hand for an account created in the Supabase Dashboard), it falls
--     back to that account's real Auth email, so username sign-in still
--     resolves. RLS
--     (correctly) stops an anonymous visitor from reading profile rows,
--     so this function is how a not-yet-signed-in login screen resolves
--     a typed username to the email Auth needs. It exposes nothing else:
--     no rows, no roles, no other accounts' data beyond the one email
--     that matches the username the caller already typed.
-- ============================================================================

alter table public.x20_profiles
  add column if not exists email text;

create or replace function public.x20_email_for_username(p_username text)
returns text
language sql
stable
security definer
set search_path = public, auth
as $$
  select coalesce(p.email, u.email)
  from public.x20_profiles p
  join auth.users u on u.id = p.user_id
  where lower(p.username) = lower(trim(p_username))
    and p.is_enabled
    and coalesce(p.email, u.email) is not null
  limit 1;
$$;
revoke all on function public.x20_email_for_username(text) from public;
grant execute on function public.x20_email_for_username(text) to anon, authenticated;
