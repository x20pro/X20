-- X20 v54 — MCP Hub saved servers table (additive only; safe to run on the live project)
-- Run in the Supabase SQL editor to save MCP connections server-side with RLS.
-- MCP connections are upserted to this table AUTOMATICALLY the moment a
-- server connects in the MCP Hub (and on tool refresh / disconnect /
-- delete), and loaded back on login, merged with the device copy.
-- SECURITY: no credential is ever stored here. Auth tokens / API keys are
-- held in the browser tab's memory for the session only and are sent only
-- to the MCP server itself. This table stores the connection's name, URL,
-- transport, auth TYPE (never the token), the header NAME when a custom
-- header is used (never its value), the discovered tool list, and status.

create table if not exists public.x20_mcp_servers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  url text not null,
  transport text not null default 'streamable',
  auth_type text not null default 'none',
  header_name text,
  tools jsonb not null default '[]'::jsonb,
  status text not null default 'saved',
  config jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.x20_mcp_servers enable row level security;

drop policy if exists x20_mcp_servers_owner on public.x20_mcp_servers;
create policy x20_mcp_servers_owner on public.x20_mcp_servers
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create index if not exists x20_mcp_servers_user_idx
  on public.x20_mcp_servers (user_id, created_at);
