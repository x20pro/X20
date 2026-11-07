-- X20 v42 — Unhash saved results table (additive only; safe to run on the live project)
-- Run in the Supabase SQL editor (project kdsngkjyzirbzqcsudgt) to enable the
-- Unhash section's explicit Save button. Until this runs, Unhash results are
-- never saved on the server — Save reports that honestly in the section, and
-- results can still be downloaded as JSON / TXT files.
-- A row is only ever created when the owner presses Save on a result;
-- unsaved Unhash results are not written anywhere.

create table if not exists public.x20_unhash_results (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  hash text not null,
  detected_type text default '',
  status text default 'not-found' check (status in ('found','decoded','not-found')),
  revealed_value text,
  method text,
  confidence text,
  analysis jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.x20_unhash_results enable row level security;

drop policy if exists x20_unhash_results_owner on public.x20_unhash_results;
create policy x20_unhash_results_owner on public.x20_unhash_results
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
