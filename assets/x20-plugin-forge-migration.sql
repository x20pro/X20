-- X20 v39 — Plugin Forge tables (additive only; safe to run on the live project)
-- Run in the Supabase SQL editor to move Forge data server-side with RLS.
-- Until this runs, the Forge keeps data in the browser store like the rest of X20.

create table if not exists public.plugin_projects (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  slug text not null,
  name text not null,
  short_description text default '',
  long_description text default '',
  category text default 'Custom',
  author text default '',
  version text default '1.0.0',
  mode text default 'quick' check (mode in ('quick','advanced','pro')),
  icon jsonb default '{}'::jsonb,
  prompt text default '',
  plan text default '',
  status text default 'draft' check (status in ('draft','published','archived')),
  visibility text default 'private' check (visibility in ('private','org','public')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (owner_id, slug)
);
create table if not exists public.plugin_manifests (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  sdk_version text not null default '1.0',
  manifest jsonb not null default '{}'::jsonb,
  permissions jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_source_versions (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  snapshot_no integer not null,
  version text not null,
  note text default '',
  files jsonb not null default '{}'::jsonb,
  files_changed text[] default '{}',
  build_result text default '',
  test_result text default '',
  author text default '',
  created_at timestamptz not null default now(),
  unique (project_id, snapshot_no)
);
create table if not exists public.plugin_dependencies (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  name text not null, version text not null, latest text default '', license text default ''
);
create table if not exists public.plugin_test_runs (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  results jsonb not null default '[]'::jsonb,
  passed integer default 0, total integer default 0,
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_error_records (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  type text not null, file text default '', message text default '',
  severity text default 'medium', resolved boolean default false,
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_releases (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  version text not null,
  notes text default '',
  visibility text default 'private',
  files jsonb not null default '{}'::jsonb,
  checksum text not null,
  created_at timestamptz not null default now(),
  unique (project_id, version)
);
create table if not exists public.marketplace_listings (
  id uuid primary key default gen_random_uuid(),
  release_id uuid not null references public.plugin_releases(id) on delete cascade,
  slug text not null, name text not null, category text default 'Custom',
  short_description text default '', icon jsonb default '{}'::jsonb,
  permissions jsonb default '[]'::jsonb, author text default '',
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_installations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  release_id uuid not null references public.plugin_releases(id) on delete cascade,
  installed_version text not null,
  previous_version text,
  enabled boolean default true,
  update_policy text default 'manual',
  installed_at timestamptz not null default now(),
  unique (user_id, release_id)
);
create table if not exists public.plugin_update_records (
  id uuid primary key default gen_random_uuid(),
  installation_id uuid references public.plugin_installations(id) on delete cascade,
  from_version text, to_version text, result text default '',
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  slug text not null, rating integer check (rating between 1 and 5),
  body text default '', created_at timestamptz not null default now()
);
create table if not exists public.plugin_runtime_logs (
  id uuid primary key default gen_random_uuid(),
  project_id uuid references public.plugin_projects(id) on delete cascade,
  level text default 'info', message text default '',
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_build_artifacts (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.plugin_projects(id) on delete cascade,
  kind text default 'preview', uri text default '',
  created_at timestamptz not null default now()
);
create table if not exists public.plugin_dev_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  project_id uuid references public.plugin_projects(id) on delete cascade,
  prompt_history jsonb default '[]'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_plugin_projects_owner on public.plugin_projects(owner_id);
create index if not exists idx_plugin_versions_project on public.plugin_source_versions(project_id);
create index if not exists idx_plugin_releases_project on public.plugin_releases(project_id);
create index if not exists idx_plugin_installs_user on public.plugin_installations(user_id);
create index if not exists idx_plugin_reviews_slug on public.plugin_reviews(slug);

alter table public.plugin_projects enable row level security;
alter table public.plugin_manifests enable row level security;
alter table public.plugin_source_versions enable row level security;
alter table public.plugin_dependencies enable row level security;
alter table public.plugin_test_runs enable row level security;
alter table public.plugin_error_records enable row level security;
alter table public.plugin_releases enable row level security;
alter table public.marketplace_listings enable row level security;
alter table public.plugin_installations enable row level security;
alter table public.plugin_update_records enable row level security;
alter table public.plugin_reviews enable row level security;
alter table public.plugin_runtime_logs enable row level security;
alter table public.plugin_build_artifacts enable row level security;
alter table public.plugin_dev_sessions enable row level security;

-- Owner-only policies for private project data; source code is never public by default.
do $$
declare t text;
begin
  foreach t in array array['plugin_manifests','plugin_source_versions','plugin_dependencies','plugin_test_runs','plugin_error_records','plugin_releases','plugin_runtime_logs','plugin_build_artifacts']
  loop
    execute format('drop policy if exists %I on public.%I', t || '_owner', t);
    execute format('create policy %I on public.%I for all using (exists (select 1 from public.plugin_projects p where p.id = %I.project_id and p.owner_id = auth.uid())) with check (exists (select 1 from public.plugin_projects p where p.id = %I.project_id and p.owner_id = auth.uid()))', t || '_owner', t, t, t);
  end loop;
end $$;
drop policy if exists plugin_projects_owner on public.plugin_projects;
create policy plugin_projects_owner on public.plugin_projects for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists plugin_installations_owner on public.plugin_installations;
create policy plugin_installations_owner on public.plugin_installations for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists plugin_dev_sessions_owner on public.plugin_dev_sessions;
create policy plugin_dev_sessions_owner on public.plugin_dev_sessions for all using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists marketplace_listings_read on public.marketplace_listings;
create policy marketplace_listings_read on public.marketplace_listings for select using (true);
drop policy if exists plugin_reviews_read on public.plugin_reviews;
create policy plugin_reviews_read on public.plugin_reviews for select using (true);
drop policy if exists plugin_reviews_insert on public.plugin_reviews;
create policy plugin_reviews_insert on public.plugin_reviews for insert with check (auth.uid() is not null);
