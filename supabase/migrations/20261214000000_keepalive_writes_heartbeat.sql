-- Free projects pause unless they see "a few user requests to the database
-- each day". A read-only `select now()` every three days was not enough, so
-- keepalive() now writes a heartbeat row and the GitHub Action calls it
-- every six hours. Already applied to project aiitajwhzjcjlckgazhq.
create table if not exists public.keepalive_heartbeat (
  id smallint primary key default 1 check (id = 1),
  pinged_at timestamptz not null default now(),
  ping_count bigint not null default 0
);

-- No policies: the table is only reachable through keepalive() below.
alter table public.keepalive_heartbeat enable row level security;
revoke all on table public.keepalive_heartbeat from anon, authenticated;

create or replace function public.keepalive()
returns timestamptz
language sql
volatile
security definer
set search_path = ''
as $$
  insert into public.keepalive_heartbeat (id, pinged_at, ping_count)
  values (1, now(), 1)
  on conflict (id) do update
    set pinged_at = excluded.pinged_at,
        ping_count = public.keepalive_heartbeat.ping_count + 1
  returning pinged_at;
$$;

revoke all on function public.keepalive() from public;
grant execute on function public.keepalive() to anon, authenticated;
