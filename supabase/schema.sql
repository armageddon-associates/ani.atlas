-- Private per-account anime libraries for ani.atlas.
create table if not exists public.user_libraries (
  user_id uuid primary key references auth.users (id) on delete cascade,
  library jsonb not null default '[]'::jsonb
    check (jsonb_typeof(library) = 'array'),
  updated_at timestamptz not null default now()
);

alter table public.user_libraries enable row level security;
revoke all on table public.user_libraries from anon, authenticated;
grant select, insert, update on table public.user_libraries to authenticated;

drop policy if exists "Users can read their own anime library" on public.user_libraries;
create policy "Users can read their own anime library"
  on public.user_libraries for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can create their own anime library" on public.user_libraries;
create policy "Users can create their own anime library"
  on public.user_libraries for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update their own anime library" on public.user_libraries;
create policy "Users can update their own anime library"
  on public.user_libraries for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
