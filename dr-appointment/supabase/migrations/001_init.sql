-- Dr Nirupama Sharma clinic booking · schema v1.0.0
-- All dates are plain DATE, slot times plain 'HH24:MI' text, "now" is always Asia/Kolkata.

create table public.settings (
  id int primary key default 1 check (id = 1),
  clinic_fee int not null default 800,
  phone_fee int not null default 500,
  clinic_minutes int not null default 25,
  phone_minutes int not null default 20,
  clinic_times text[] not null default '{18:30,18:55,19:20,19:45}',
  phone_times text[] not null default '{20:15,20:35,20:55}',
  closed_weekdays int[] not null default '{0}',          -- 0 = Sunday
  days_ahead int not null default 7,
  cutoff_hours int not null default 2,
  upi_id text not null default '9911225448@ptaxis',
  upi_name text not null default 'NIRUPAMA SHARMA',
  doctor_whatsapp text not null default '919911225448',
  updated_at timestamptz not null default now()
);
insert into public.settings default values;

create table public.admins (email text primary key);
insert into public.admins values ('drnirupama12@gmail.com');

create table public.closures (
  day date not null,
  ctype text not null check (ctype in ('C','P')),
  slot text not null,                                    -- 'HH24:MI' or '*' for whole day
  created_at timestamptz not null default now(),
  primary key (day, ctype, slot)
);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  token text not null,
  day date not null,
  ctype text not null check (ctype in ('C','P')),
  slot text not null,
  status text not null check (status in ('held','booked','cancelled','expired')),
  hold_expires timestamptz,
  patient_name text not null,
  mobile text not null,
  age int,
  visit_type text,
  complaint text,
  whatsapp_optin boolean not null default true,
  amount int,
  utr text,
  created_at timestamptz not null default now(),
  confirmed_at timestamptz,
  cancelled_at timestamptz,
  notified_patient_at timestamptz,
  notified_doctor_at timestamptz,
  notify_log text
);
create unique index bookings_active_slot on public.bookings (day, ctype, slot) where status in ('held','booked');
create index bookings_day on public.bookings (day);

-- helpers ------------------------------------------------------------------
create or replace function public.ist_now() returns timestamp language sql stable
set search_path = public as $$ select (now() at time zone 'Asia/Kolkata') $$;

create or replace function public.is_admin() returns boolean language sql stable security definer
set search_path = public as $$
  select exists (select 1 from admins where lower(email) = lower(coalesce(auth.jwt()->>'email','')))
$$;

create or replace function public.expire_holds() returns void language sql security definer
set search_path = public as $$
  update bookings set status = 'expired' where status = 'held' and hold_expires < now()
$$;

-- public: availability (no patient data) -----------------------------------
create or replace function public.get_availability()
returns table (day date, ctype text, slot text, status text)
language plpgsql stable security definer set search_path = public as $$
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
      else 'open'
    end
  from d cross join t
  order by 1, 2, 3;
end $$;

-- public: hold a slot for 10 minutes while the patient pays ------------------
create or replace function public.hold_slot(p_day date, p_ctype text, p_slot text, p_name text, p_mobile text,
  p_age int default null, p_visit text default null, p_complaint text default null, p_optin boolean default true)
returns json language plpgsql security definer set search_path = public as $$
declare s settings; st text; idx int; tok text; bid uuid; amt int;
begin
  select * into s from settings where id = 1;
  p_name := btrim(coalesce(p_name,''));
  p_mobile := regexp_replace(coalesce(p_mobile,''), '\D', '', 'g');
  if length(p_mobile) = 12 and left(p_mobile,2) = '91' then p_mobile := right(p_mobile,10); end if;
  if length(p_name) < 2 or length(p_name) > 80 then raise exception 'Please enter the patient name.'; end if;
  if p_mobile !~ '^[6-9][0-9]{9}$' then raise exception 'Please enter a valid 10-digit mobile number.'; end if;
  perform expire_holds();
  select a.status into st from get_availability() a where a.day = p_day and a.ctype = p_ctype and a.slot = p_slot;
  if st is null then raise exception 'This slot is not available for booking.'; end if;
  if st <> 'open' then raise exception 'Sorry, this slot was just taken or closed. Please pick another.'; end if;
  update bookings set status = 'expired' where mobile = p_mobile and status = 'held';
  idx := array_position(case when p_ctype = 'C' then s.clinic_times else s.phone_times end, p_slot);
  tok := 'NS-' || p_ctype || to_char(p_day, 'MMDD') || '-' || lpad(idx::text, 2, '0');
  amt := case when p_ctype = 'C' then s.clinic_fee else s.phone_fee end;
  insert into bookings (token, day, ctype, slot, status, hold_expires, patient_name, mobile, age, visit_type, complaint, whatsapp_optin)
  values (tok, p_day, p_ctype, p_slot, 'held', now() + interval '10 minutes', p_name, p_mobile, p_age,
          left(p_visit, 40), left(p_complaint, 500), coalesce(p_optin, true))
  returning id into bid;
  return json_build_object('hold_id', bid, 'token', tok, 'amount', amt, 'upi_id', s.upi_id, 'upi_name', s.upi_name,
                           'expires_in', 600);
exception when unique_violation then
  raise exception 'Sorry, this slot was just taken. Please pick another.';
end $$;

-- public: patient marks fees paid -> booking confirmed straight away ---------
create or replace function public.confirm_booking(p_hold uuid, p_amount int, p_utr text default null)
returns json language plpgsql security definer set search_path = public as $$
declare b bookings;
begin
  select * into b from bookings where id = p_hold for update;
  if b.id is null then raise exception 'Booking not found.'; end if;
  if b.status = 'booked' then return json_build_object('token', b.token, 'status', 'booked'); end if;
  if p_amount is null or p_amount <= 0 or p_amount > 100000 then raise exception 'Please enter the amount you paid.'; end if;
  if b.status = 'held' or (b.status = 'expired' and not exists (
       select 1 from bookings o where o.day = b.day and o.ctype = b.ctype and o.slot = b.slot and o.id <> b.id
       and o.status in ('held','booked'))) then
    update bookings set status = 'booked', amount = p_amount, utr = nullif(left(regexp_replace(coalesce(p_utr,''),'\s','','g'), 30), ''),
      confirmed_at = now(), hold_expires = null where id = b.id;
    return json_build_object('token', b.token, 'status', 'booked');
  end if;
  raise exception 'Sorry, your 10-minute hold ran out and the slot was taken. Please contact the clinic on WhatsApp for your payment.';
end $$;

-- security -------------------------------------------------------------------
alter table public.settings enable row level security;
alter table public.admins enable row level security;
alter table public.closures enable row level security;
alter table public.bookings enable row level security;

create policy settings_read on public.settings for select using (true);
create policy settings_admin on public.settings for update to authenticated using (is_admin()) with check (is_admin());
create policy closures_admin on public.closures for all to authenticated using (is_admin()) with check (is_admin());
create policy bookings_admin_read on public.bookings for select to authenticated using (is_admin());
create policy bookings_admin_update on public.bookings for update to authenticated using (is_admin()) with check (is_admin());
create policy admins_self on public.admins for select to authenticated using (is_admin());

revoke all on function public.expire_holds() from public, anon, authenticated;
grant execute on function public.get_availability() to anon, authenticated;
grant execute on function public.hold_slot(date,text,text,text,text,int,text,text,boolean) to anon, authenticated;
grant execute on function public.confirm_booking(uuid,int,text) to anon, authenticated;
grant execute on function public.is_admin() to authenticated;
