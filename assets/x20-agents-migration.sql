-- X20 v43 — Bot & Agent Studio saved agents table (additive only; safe to run on the live project)
-- Run in the Supabase SQL editor to move Bot & Agent Studio Save server-side with RLS.
-- Until this runs, agents are never saved on the server — the Save button
-- reports that honestly in the section.
-- A row is only ever created when the owner presses Save on an agent;
-- unsaved agents are not written anywhere.

create table if not exists public.x20_agents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  kind text not null default 'agent',
  agent_type text not null default 'assistant',
  prompt text not null default '',
  icon text not null default 'bot',
  color text not null default '#00e5ff',
  permissions jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.x20_agents enable row level security;

drop policy if exists x20_agents_owner on public.x20_agents;
create policy x20_agents_owner on public.x20_agents
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
