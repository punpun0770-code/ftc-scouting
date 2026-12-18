-- FTC SCOUTING HUB: PUBLIC GUEST + GOOGLE AUTH + ADMIN SECURITY MIGRATION
-- Run this in Supabase SQL Editor AFTER backing up important data.
-- Existing app_state / scouting_reports / team_comments rows are preserved.
-- IMPORTANT: After running, add your Google account email as an admin (instructions in README).

begin;

create table if not exists public.app_state (
  id text primary key,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create table if not exists public.scouting_reports (
  id text primary key,
  team_number text not null,
  author text not null,
  "values" jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create table if not exists public.team_comments (
  id text primary key,
  team_number text not null,
  author text not null,
  body text not null,
  created_at timestamptz not null default now()
);

alter table public.app_state add column if not exists payload jsonb not null default '{}'::jsonb;
alter table public.app_state add column if not exists updated_at timestamptz not null default now();
alter table public.scouting_reports add column if not exists team_number text;
alter table public.scouting_reports add column if not exists author text;
alter table public.scouting_reports add column if not exists "values" jsonb not null default '{}'::jsonb;
alter table public.scouting_reports add column if not exists updated_at timestamptz not null default now();
alter table public.scouting_reports add column if not exists owner_id uuid references auth.users(id) on delete set null;
alter table public.team_comments add column if not exists team_number text;
alter table public.team_comments add column if not exists author text;
alter table public.team_comments add column if not exists body text;
alter table public.team_comments add column if not exists created_at timestamptz not null default now();
alter table public.team_comments add column if not exists owner_id uuid references auth.users(id) on delete set null;

create table if not exists public.ftc_admins (
  email text primary key,
  created_at timestamptz not null default now()
);
alter table public.ftc_admins enable row level security;
revoke all on public.ftc_admins from anon, authenticated, public;

create or replace function public.is_ftc_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.ftc_admins a
    where lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;
revoke all on function public.is_ftc_admin() from public, anon;
grant execute on function public.is_ftc_admin() to authenticated;

-- Remove every previous policy on these tables so permissive prototype policies
-- cannot accidentally continue granting unintended access.
do $$
declare p record;
begin
  for p in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in ('app_state','scouting_reports','team_comments')
  loop
    execute format('drop policy if exists %I on %I.%I', p.policyname, p.schemaname, p.tablename);
  end loop;
end $$;

alter table public.app_state enable row level security;
alter table public.scouting_reports enable row level security;
alter table public.team_comments enable row level security;

revoke all on public.app_state, public.scouting_reports, public.team_comments from anon, public;
grant usage on schema public to anon, authenticated;
-- Public visitors can read shared directory, scouting reports and comments.
grant select on public.app_state, public.scouting_reports, public.team_comments to anon;
-- Unauthenticated public visitors can read only. Guests use Supabase anonymous Auth and
-- therefore receive the authenticated role plus their own auth.uid().
grant select, insert, update, delete on public.app_state to authenticated;
grant select, insert, update, delete on public.scouting_reports to authenticated;
grant select, insert, update, delete on public.team_comments to authenticated;

-- Public visitors can read the shared directory and reports. Guest sessions can also read these rows.
create policy "public_read_app_state" on public.app_state
for select to anon, authenticated using (true);
create policy "admins_manage_app_state" on public.app_state
for all to authenticated using (public.is_ftc_admin()) with check (public.is_ftc_admin());

create policy "public_read_reports" on public.scouting_reports
for select to anon, authenticated using (true);
-- Guest users are Supabase anonymous-auth users (role authenticated), not raw anon visitors.
-- This gives each Guest a stable auth.uid() on that browser so only they can edit their report.
create policy "scouts_insert_own_reports" on public.scouting_reports
for insert to authenticated with check (owner_id = auth.uid() or public.is_ftc_admin());
create policy "scouts_update_own_reports" on public.scouting_reports
for update to authenticated using (owner_id = auth.uid() or public.is_ftc_admin())
with check (owner_id = auth.uid() or public.is_ftc_admin());
create policy "admins_delete_reports" on public.scouting_reports
for delete to authenticated using (public.is_ftc_admin());

-- Comments are public to read; posting/editing requires a permanent Google-authenticated account.
create policy "public_read_comments" on public.team_comments
for select to anon, authenticated using (true);
create policy "scouts_insert_own_comments" on public.team_comments
for insert to authenticated with check (
  (owner_id = auth.uid() and coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) = false)
  or public.is_ftc_admin()
);
create policy "scouts_update_own_comments" on public.team_comments
for update to authenticated using (
  (owner_id = auth.uid() and coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) = false)
  or public.is_ftc_admin()
)
with check (
  (owner_id = auth.uid() and coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) = false)
  or public.is_ftc_admin()
);
create policy "admins_delete_comments" on public.team_comments
for delete to authenticated using (public.is_ftc_admin());

-- Atomic team deletion: report/comment rows and team directory entry are removed together.
create or replace function public.admin_delete_team(p_team_number text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_ftc_admin() then
    raise exception 'Admin access required';
  end if;

  delete from public.scouting_reports where team_number = p_team_number;
  delete from public.team_comments where team_number = p_team_number;

  update public.app_state
  set payload = jsonb_set(
    coalesce(payload, '{}'::jsonb),
    '{teams}',
    coalesce(
      (select jsonb_agg(team_item)
       from jsonb_array_elements(coalesce(payload -> 'teams', '[]'::jsonb)) as team_item
       where team_item ->> 'team_number' <> p_team_number),
      '[]'::jsonb
    ),
    true
  ),
  updated_at = now()
  where id = 'main';
end;
$$;
revoke all on function public.admin_delete_team(text) from public, anon;
grant execute on function public.admin_delete_team(text) to authenticated;

-- Realtime publication setup is idempotent; it will not add an existing table twice.
do $$
declare t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['app_state','scouting_reports','team_comments'] loop
      if not exists (
        select 1 from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = t
      ) then
        execute format('alter publication supabase_realtime add table public.%I', t);
      end if;
    end loop;
  end if;
end $$;


-- Initial administrator account (safe to run repeatedly).
insert into public.ftc_admins(email)
values (lower('punpun0770@gmail.com'))
on conflict (email) do nothing;

commit;

-- AFTER adding your Google email, run this separately (replace the example email):
-- insert into public.ftc_admins(email) values (lower('YOUR_GOOGLE_EMAIL@gmail.com'))
-- on conflict (email) do nothing;
