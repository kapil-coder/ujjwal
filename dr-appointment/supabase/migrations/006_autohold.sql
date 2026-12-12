-- v1.5.0 · 12 Dec 2026 · Auto-hold: keep back a random share of free slots every day.
-- Picked once per date (stable on refresh), never touches real bookings, admin can release any slot.
alter table public.settings
  add column if not exists autohold_enabled boolean not null default true,
  add column if not exists autohold_pct int not null default 50 check (autohold_pct between 0 and 100),
  add column if not exists autohold_release_hours int not null default 4 check (autohold_release_hours >= 0), -- 0 = never release
  add column if not exists autohold_label text not null default 'booked' check (autohold_label in ('booked','closed'));

create table if not exists public.autoholds (
  day date not null, ctype text not null check (ctype in ('C','P')), slot text not null,
  created_at timestamptz not null default now(), primary key (day, ctype, slot));
create table if not exists public.autohold_days (day date primary key, picked_at timestamptz not null default now());
alter table public.autoholds enable row level security;
alter table public.autohold_days enable row level security;
create policy autoholds_admin on public.autoholds for all to authenticated using (is_admin()) with check (is_admin());
create policy autohold_days_admin on public.autohold_days for all to authenticated using (is_admin()) with check (is_admin());

-- Pick for every bookable date not yet picked. Count per type = floor(slots × pct / 100), chosen from open slots.
create or replace function public.pick_autoholds() returns int language plpgsql security definer set search_path = public as $$
declare s settings; d date; k text; n int; total int := 0;
begin
  select * into s from settings where id = 1;
  if not s.autohold_enabled then return 0; end if;
  for d in select distinct a.day from get_availability() a
           where not exists (select 1 from autohold_days x where x.day = a.day) order by 1 loop
    foreach k in array array['C','P'] loop
      n := floor(coalesce(array_length(case when k = 'C' then s.clinic_times else s.phone_times end, 1), 0) * s.autohold_pct / 100.0);
      insert into autoholds (day, ctype, slot)
        select a.day, a.ctype, a.slot from get_availability() a
         where a.day = d and a.ctype = k and a.status = 'open' order by random() limit n
        on conflict do nothing;
      get diagnostics n = row_count; total := total + n;
    end loop;
    insert into autohold_days (day) values (d) on conflict do nothing;
  end loop;
  return total;
end $$;
revoke execute on function public.pick_autoholds() from public, anon, authenticated;

create or replace function public.get_availability()
 returns table(day date, ctype text, slot text, status text)
 language plpgsql stable security definer set search_path to 'public' as $function$
declare s settings; today date := (ist_now())::date;
begin
  select * into s from settings where id = 1;
  return query
  with d as (select g::date as day from generate_series(today, today + s.days_ahead, interval '1 day') g),
  t as (select 'C'::text as ctype, x as slot from unnest(s.clinic_times) x
        union all select 'P', x from unnest(s.phone_times) x)
  select d.day, t.ctype, t.slot,
    case
      when extract(dow from d.day)::int = any(s.closed_weekdays) then 'closed'
      when exists (select 1 from closures c where c.day = d.day and c.ctype = t.ctype and c.slot in ('*', t.slot)) then 'closed'
      when exists (select 1 from bookings b where b.day = d.day and b.ctype = t.ctype and b.slot = t.slot
                   and (b.status = 'booked' or (b.status = 'held' and b.hold_expires > now()))) then 'booked'
      when (d.day + t.slot::time) - make_interval(hours => s.cutoff_hours) < ist_now() then 'past'
      when s.autohold_enabled and exists (select 1 from autoholds h where h.day = d.day and h.ctype = t.ctype and h.slot = t.slot)
           and (s.autohold_release_hours = 0 or (d.day + t.slot::time) - make_interval(hours => s.autohold_release_hours) > ist_now())
        then s.autohold_label
      else 'open'
    end
  from d cross join t
  order by 1, 2, 3;
end $function$;

-- Run hourly at :07 so a newly opened date is picked within the hour.
select cron.schedule('autohold-pick', '7 * * * *', 'select public.pick_autoholds()');
