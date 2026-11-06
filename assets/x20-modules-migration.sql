-- ============================================================================
-- X20 — module tables (20261106200000_x20_modules.sql)
-- Run this file ONCE in: Supabase Dashboard → SQL Editor → New query → Run.
-- Project: kdsngkjyzirbzqcsudgt
--
-- Adds the server-side tables for the 20 X20 modules: module registry,
-- execution jobs, job results, execution logs, environment snapshots,
-- workspace checkpoints, technical knowledge, investigation records,
-- distributed nodes, simulation results, compliance assessments and
-- saved reports.
--
-- Rules:
--   * Every row is owned by one user (user_id). A signed-in user can only
--     read/write their OWN module data; a profile with role = 'admin'
--     (public.x20_is_admin(), created by the original X20 migration) can
--     read all of it.
--   * This file ONLY ADDS new x20_mod_* tables. It never touches the
--     existing tables x20_profiles, x20_user_activity, x20_saved_wallets
--     or x20_user_settings, and it deletes nothing.
--   * No secrets are stored here. Capsule/checkpoint payloads must never
--     contain private keys, seed phrases or credentials — enforced in the
--     app (capsules carry containsCredentials = false).
--   * Safe to re-run: IF NOT EXISTS / DROP POLICY IF EXISTS throughout.
-- ============================================================================

create extension if not exists pgcrypto;

-- ------------------------------------------------------------- registry
create table if not exists public.x20_mod_registry (
  key         text primary key,
  name        text not null,
  tag         text,
  terminal_cmd text not null,
  enabled     boolean not null default true,
  updated_at  timestamptz not null default now()
);
insert into public.x20_mod_registry (key, name, tag, terminal_cmd) values
  ('chronos','X20 CHRONOS','Computational Rewind','chronos'),
  ('polyglot','X20 POLYGLOT','Universal Technical Translator','polyglot'),
  ('holodeck','X20 HOLODECK','Interactive Digital Environments','holodeck'),
  ('autopsy','X20 AUTOPSY','Deep Failure Investigation','autopsy'),
  ('synth','X20 SYNTH','Custom Tool Creation','synth'),
  ('datagravity','X20 DATAGRAVITY','Massive Data Exploration','datagravity'),
  ('mirror','X20 MIRROR','Digital Environment Duplication','mirror'),
  ('autocompiler','X20 AUTOCOMPILER','Intelligent Build Laboratory','autocompiler'),
  ('synapse','X20 SYNAPSE','Cross-Tool Intelligence','synapse'),
  ('capsule','X20 TIME CAPSULE','Portable Computing Environments','capsule'),
  ('blacksite','X20 BLACKSITE','Adversarial Testing Arena','blacksite'),
  ('quantum','X20 QUANTUM LAB','Advanced Computing Research','quantum'),
  ('memory','X20 MEMORY VAULT','Technical Knowledge Preservation','memory'),
  ('observer','X20 OBSERVER','Visual Computer Understanding','observer'),
  ('fabric','X20 FABRIC','Distributed Computing','fabric'),
  ('protocol','X20 PROTOCOL LAB','Protocol Inspection & Encoding','protocol'),
  ('resurrection','X20 DATA RESURRECTION','File Integrity & Repair','resurrection'),
  ('hardware','X20 HARDWARE LAB','Devices via Browser APIs','hardware'),
  ('compliance','X20 COMPLIANCE ENGINE','Assessments & Gap Analysis','compliance'),
  ('twin','X20 DIGITAL TWIN','Change Simulation','twin')
on conflict (key) do update set name = excluded.name, tag = excluded.tag,
  terminal_cmd = excluded.terminal_cmd, updated_at = now();
alter table public.x20_mod_registry enable row level security;
drop policy if exists x20_mod_registry_select on public.x20_mod_registry;
create policy x20_mod_registry_select on public.x20_mod_registry
  for select using (auth.uid() is not null);
drop policy if exists x20_mod_registry_write on public.x20_mod_registry;
create policy x20_mod_registry_write on public.x20_mod_registry
  for all using (public.x20_is_admin()) with check (public.x20_is_admin());

-- -------------------------------------------------------- execution jobs
create table if not exists public.x20_mod_jobs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  module_key text not null,
  status     text not null default 'queued'
             check (status in ('queued','running','completed','failed','cancelled')),
  input      jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists x20_mod_jobs_user_idx
  on public.x20_mod_jobs (user_id, created_at desc);
create index if not exists x20_mod_jobs_module_idx
  on public.x20_mod_jobs (module_key, status);
alter table public.x20_mod_jobs enable row level security;

-- --------------------------------------------------------- job results
create table if not exists public.x20_mod_job_results (
  id         uuid primary key default gen_random_uuid(),
  job_id     uuid not null references public.x20_mod_jobs (id) on delete cascade,
  user_id    uuid not null,
  result     jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_results_job_idx
  on public.x20_mod_job_results (job_id);
alter table public.x20_mod_job_results enable row level security;

-- -------------------------------------------------------- execution logs
create table if not exists public.x20_mod_logs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  module_key text not null,
  level      text not null default 'info' check (level in ('info','warn','error')),
  message    text not null,
  details    jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_logs_user_idx
  on public.x20_mod_logs (user_id, created_at desc);
alter table public.x20_mod_logs enable row level security;

-- -------------------------------------------------- environment snapshots
create table if not exists public.x20_mod_env_snapshots (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  name       text not null,
  snapshot   jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_env_user_idx
  on public.x20_mod_env_snapshots (user_id, created_at desc);
alter table public.x20_mod_env_snapshots enable row level security;

-- --------------------------------------------------- workspace checkpoints
create table if not exists public.x20_mod_checkpoints (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  name       text not null,
  state      jsonb not null default '{}'::jsonb,
  sha256     text not null,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_checkpoints_user_idx
  on public.x20_mod_checkpoints (user_id, created_at desc);
alter table public.x20_mod_checkpoints enable row level security;

-- ----------------------------------------------------- technical knowledge
create table if not exists public.x20_mod_knowledge (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  title      text not null,
  body       text not null,
  source     text,
  version    integer not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists x20_mod_knowledge_user_idx
  on public.x20_mod_knowledge (user_id, updated_at desc);
alter table public.x20_mod_knowledge enable row level security;

-- --------------------------------------------------- investigation records
create table if not exists public.x20_mod_investigations (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  title      text,
  log_excerpt text,
  report     text not null,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_investigations_user_idx
  on public.x20_mod_investigations (user_id, created_at desc);
alter table public.x20_mod_investigations enable row level security;

-- -------------------------------------------------------- distributed nodes
create table if not exists public.x20_mod_nodes (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  node_label text not null,
  kind       text not null default 'browser-worker',
  is_online  boolean not null default true,
  jobs_run   integer not null default 0,
  last_seen  timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_nodes_user_idx
  on public.x20_mod_nodes (user_id);
alter table public.x20_mod_nodes enable row level security;

-- ------------------------------------------------------ simulation results
create table if not exists public.x20_mod_simulations (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  module_key text not null,
  kind       text not null,
  input      jsonb not null default '{}'::jsonb,
  result     jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_simulations_user_idx
  on public.x20_mod_simulations (user_id, created_at desc);
alter table public.x20_mod_simulations enable row level security;

-- ------------------------------------------------- compliance assessments
create table if not exists public.x20_mod_compliance (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  framework  text not null,
  score      integer not null check (score >= 0 and score <= 100),
  gaps       jsonb not null default '[]'::jsonb,
  report     text,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_compliance_user_idx
  on public.x20_mod_compliance (user_id, created_at desc);
alter table public.x20_mod_compliance enable row level security;

-- ------------------------------------------------------------ saved reports
create table if not exists public.x20_mod_reports (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  module_key text not null,
  title      text,
  report     text not null,
  created_at timestamptz not null default now()
);
create index if not exists x20_mod_reports_user_idx
  on public.x20_mod_reports (user_id, created_at desc);
alter table public.x20_mod_reports enable row level security;

-- ------------------------------------------------------------ RLS policies
-- Same shape for every owned table: the owner has full access to their
-- own rows; an enabled admin can read all rows (support/audit) but can
-- only write through the owner's rows rule plus admin policies below.
do $$
declare t text;
begin
  foreach t in array array[
    'x20_mod_jobs','x20_mod_job_results','x20_mod_logs',
    'x20_mod_env_snapshots','x20_mod_checkpoints','x20_mod_knowledge',
    'x20_mod_investigations','x20_mod_nodes','x20_mod_simulations',
    'x20_mod_compliance','x20_mod_reports'
  ]
  loop
    execute format('drop policy if exists %I on public.%I', t || '_select', t);
    execute format(
      'create policy %I on public.%I for select using (auth.uid() = user_id or public.x20_is_admin())',
      t || '_select', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert', t);
    execute format(
      'create policy %I on public.%I for insert with check (auth.uid() = user_id)',
      t || '_insert', t);
    execute format('drop policy if exists %I on public.%I', t || '_update', t);
    execute format(
      'create policy %I on public.%I for update using (auth.uid() = user_id) with check (auth.uid() = user_id)',
      t || '_update', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete', t);
    execute format(
      'create policy %I on public.%I for delete using (auth.uid() = user_id or public.x20_is_admin())',
      t || '_delete', t);
  end loop;
end $$;
