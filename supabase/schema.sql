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

-- Subscription entitlements are written by a future trusted payment webhook.
-- Browser users can read only their own active plan and cannot edit entitlements.
create table if not exists public.user_subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  plan text not null check (plan in ('monthly', 'quarterly', 'annual')),
  status text not null check (status in ('active', 'cancelled', 'expired', 'past_due')),
  current_period_end timestamptz not null,
  updated_at timestamptz not null default now()
);

alter table public.user_subscriptions enable row level security;
revoke all on table public.user_subscriptions from anon, authenticated;
grant select on table public.user_subscriptions to authenticated;
grant all on table public.user_subscriptions to service_role;

drop policy if exists "Users can read their own subscription" on public.user_subscriptions;
create policy "Users can read their own subscription"
  on public.user_subscriptions for select
  to authenticated
  using ((select auth.uid()) = user_id);

-- Enforce the free tier in Postgres as well as in the UI, so a modified client
-- cannot sync more than five series. Existing libraries over the limit may be
-- edited or reduced, but cannot grow until a paid plan is active.
create or replace function public.enforce_anime_library_plan_limit()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
declare
  paid_plan_active boolean;
  new_series_count integer;
  old_series_count integer := 0;
begin
  select exists (
    select 1
    from public.user_subscriptions
    where user_id = new.user_id
      and plan in ('monthly', 'quarterly', 'annual')
      and status = 'active'
      and current_period_end > pg_catalog.now()
  ) into paid_plan_active;

  if paid_plan_active then
    return new;
  end if;

  new_series_count := pg_catalog.jsonb_array_length(new.library);
  if tg_op = 'UPDATE' then
    old_series_count := pg_catalog.jsonb_array_length(old.library);
  end if;

  if new_series_count > 5 and (tg_op = 'INSERT' or new_series_count > old_series_count) then
    raise exception 'Free plan supports up to 5 series. Choose a paid plan to add more.'
      using errcode = '23514';
  end if;

  return new;
end;
$$;

revoke execute on function public.enforce_anime_library_plan_limit() from public, anon, authenticated;

drop trigger if exists enforce_anime_library_plan_limit on public.user_libraries;
create trigger enforce_anime_library_plan_limit
  before insert or update of library on public.user_libraries
  for each row execute function public.enforce_anime_library_plan_limit();
