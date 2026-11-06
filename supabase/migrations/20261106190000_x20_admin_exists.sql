-- ============================================================================
-- X20 — admin-exists check (incremental update)
-- Run this file ONCE in: Supabase Dashboard → SQL Editor → New query → Run.
-- Project: kdsngkjyzirbzqcsudgt
--
-- ONLY needed if you already ran
--   20261106130000_create_x20_all_tables.sql
-- before this file existed. (It is also included at the end of that file,
-- so a fresh run of the consolidated file covers it. Safe to re-run.)
--
-- Why: X20 asks the server "does any admin exist?" on EVERY load, on EVERY
-- device, BEFORE deciding between first-time setup and login — so an admin
-- created on one device locks setup on all devices. RLS (correctly) stops
-- an anonymous visitor from reading x20_profiles rows, so this
-- security-definer function answers with a single boolean and nothing
-- else — no usernames, no emails, no rows. Safe for anon to call.
-- ============================================================================

create or replace function public.x20_admin_exists()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.x20_profiles p where p.role = 'admin'
  );
$$;
revoke all on function public.x20_admin_exists() from public;
grant execute on function public.x20_admin_exists() to anon, authenticated;
