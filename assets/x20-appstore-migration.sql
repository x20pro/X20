-- X20 v56 — AppStore apps table (additive only; safe to run on the live project)
-- Run in the Supabase SQL editor to save AppStore apps server-side with RLS.
-- Apps built or installed in the AppStore are upserted to this table
-- AUTOMATICALLY the moment they are built (and on edit / uninstall), and
-- loaded back on login, merged with the device copy.
-- SECURITY: an app's source (html/css/js) is the owner's own code, stored
-- under their account with owner-only RLS. No credentials, tokens or keys
-- are ever stored here — an app that needs a key must ask its user for it
-- at run time, inside its own sandbox.

create table if not exists public.x20_appstore_apps (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  description text not null default '',
  icon text not null default '▦',
  color text not null default '#0e7490',
  version text not null default '1.0.0',
  html text not null default '',
  css text not null default '',
  js text not null default '',
  perms jsonb not null default '{}'::jsonb,
  installed boolean not null default true,
  config jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.x20_appstore_apps enable row level security;

drop policy if exists x20_appstore_apps_owner on public.x20_appstore_apps;
create policy x20_appstore_apps_owner on public.x20_appstore_apps
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create index if not exists x20_appstore_apps_user_idx
  on public.x20_appstore_apps (user_id, created_at);
