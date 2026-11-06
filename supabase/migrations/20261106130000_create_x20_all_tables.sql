-- ============================================================================
-- X20 — one-time server setup (consolidated)
-- Run this file ONCE in: Supabase Dashboard → SQL Editor → New query → Run.
-- Project: kdsngkjyzirbzqcsudgt
--
-- Creates every table X20 uses, with Row Level Security (RLS):
--   x20_profiles       — accounts: role (admin/user), enabled flag, permissions
--   x20_user_activity  — server-side activity log (logins, checks, saves, …)
--   x20_saved_wallets  — wallets the owner explicitly pressed Save on
--   x20_user_settings  — per-user settings (sound, display, workspace prefs)
--
-- Rules enforced by RLS, not by the app:
--   * A signed-in user can only read/write their OWN saved wallets & settings.
--   * A user can only read their OWN profile and their OWN activity.
--   * Only a profile with role = 'admin' can read/write ALL profiles and ALL
--     activity (that is what powers Admin · Users and Admin · Live Activity).
--   * Failed-login rows (user_id NULL, action 'login_failed') may be inserted
--     without a session so the admin can see them; nothing else anonymous.
--
-- Passwords are NEVER stored here — they live in Supabase Auth only.
-- No keys, no secrets, no Service Role anything in this file.
-- Safe to re-run: tables/policies use IF NOT EXISTS / DROP POLICY IF EXISTS.
-- ============================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- profiles
create table if not exists public.x20_profiles (
  user_id     uuid primary key,
  username    text not null unique,
  email       text,
  role        text not null default 'user' check (role in ('admin', 'user')),
  created_by  uuid,
  is_enabled  boolean not null default true,
  permissions jsonb not null default '{}'::jsonb,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
alter table public.x20_profiles enable row level security;

-- Helper: is the CALLER an enabled admin? security definer so the policies
-- below can check the caller's own profile row without RLS recursion.
create or replace function public.x20_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.x20_profiles p
    where p.user_id = auth.uid() and p.role = 'admin' and p.is_enabled
  );
$$;

drop policy if exists x20_profiles_select on public.x20_profiles;
create policy x20_profiles_select on public.x20_profiles
  for select using (auth.uid() = user_id or public.x20_is_admin());

drop policy if exists x20_profiles_insert on public.x20_profiles;
create policy x20_profiles_insert on public.x20_profiles
  for insert with check (auth.uid() = user_id or public.x20_is_admin());

drop policy if exists x20_profiles_update on public.x20_profiles;
create policy x20_profiles_update on public.x20_profiles
  for update using (public.x20_is_admin()) with check (public.x20_is_admin());

drop policy if exists x20_profiles_delete on public.x20_profiles;
create policy x20_profiles_delete on public.x20_profiles
  for delete using (public.x20_is_admin());

-- ---------------------------------------------------------------- activity
create table if not exists public.x20_user_activity (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid,
  username   text,
  action     text not null,
  feature    text,
  details    jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists x20_user_activity_created_idx
  on public.x20_user_activity (created_at desc);
create index if not exists x20_user_activity_user_idx
  on public.x20_user_activity (username);
alter table public.x20_user_activity enable row level security;

drop policy if exists x20_activity_select on public.x20_user_activity;
create policy x20_activity_select on public.x20_user_activity
  for select using (auth.uid() = user_id or public.x20_is_admin());

drop policy if exists x20_activity_insert on public.x20_user_activity;
create policy x20_activity_insert on public.x20_user_activity
  for insert with check (
    (user_id is null and action = 'login_failed')
    or auth.uid() = user_id
    or public.x20_is_admin()
  );

drop policy if exists x20_activity_update on public.x20_user_activity;
create policy x20_activity_update on public.x20_user_activity
  for update using (public.x20_is_admin()) with check (public.x20_is_admin());

drop policy if exists x20_activity_delete on public.x20_user_activity;
create policy x20_activity_delete on public.x20_user_activity
  for delete using (public.x20_is_admin());

-- ------------------------------------------------------------ saved wallets
-- One row per (owner, network, address): re-saving updates, never duplicates.
-- Stores the address, balance, first-seen, tx count and the transaction list
-- fetched at save time. Seed phrases and private keys are NEVER stored here.
create table if not exists public.x20_saved_wallets (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null,
  network      text not null,
  address      text not null,
  label        text not null default '',
  source       text not null default '',
  balance      text,
  first_seen   timestamptz,
  tx_count     integer,
  transactions jsonb not null default '[]'::jsonb,
  saved_at     timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (user_id, network, address)
);
create index if not exists x20_saved_wallets_user_idx
  on public.x20_saved_wallets (user_id);
alter table public.x20_saved_wallets enable row level security;

drop policy if exists x20_saved_select on public.x20_saved_wallets;
create policy x20_saved_select on public.x20_saved_wallets
  for select using (auth.uid() = user_id);

drop policy if exists x20_saved_insert on public.x20_saved_wallets;
create policy x20_saved_insert on public.x20_saved_wallets
  for insert with check (auth.uid() = user_id);

drop policy if exists x20_saved_update on public.x20_saved_wallets;
create policy x20_saved_update on public.x20_saved_wallets
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists x20_saved_delete on public.x20_saved_wallets;
create policy x20_saved_delete on public.x20_saved_wallets
  for delete using (auth.uid() = user_id);

-- ------------------------------------------------------------ user settings
create table if not exists public.x20_user_settings (
  user_id    uuid primary key,
  settings   jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.x20_user_settings enable row level security;

drop policy if exists x20_settings_select on public.x20_user_settings;
create policy x20_settings_select on public.x20_user_settings
  for select using (auth.uid() = user_id);

drop policy if exists x20_settings_insert on public.x20_user_settings;
create policy x20_settings_insert on public.x20_user_settings
  for insert with check (auth.uid() = user_id);

drop policy if exists x20_settings_update on public.x20_user_settings;
create policy x20_settings_update on public.x20_user_settings
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists x20_settings_delete on public.x20_user_settings;
create policy x20_settings_delete on public.x20_user_settings
  for delete using (auth.uid() = user_id);

-- ------------------------------------------------------- admin existence
-- X20 asks the server "does any admin exist?" on EVERY load, on EVERY
-- device, BEFORE it decides between first-time setup and login. RLS above
-- (correctly) stops an anonymous visitor from reading profile rows, so
-- this security-definer function answers with a single boolean and nothing
-- else — no usernames, no emails, no rows. Safe for anon to call.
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

-- ------------------------------------------------------- username sign-in
-- Accounts sign up with a REAL email (Supabase Auth rejects made-up
-- addresses), stored on the profile row. The login screen accepts the
-- username OR the email; this security-definer function resolves one
-- exact username to its email (or NULL) for a not-yet-signed-in visitor,
-- exposing nothing else. Safe for anon to call.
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
