-- v1.2.0 · clinic address, facilities ticker, WhatsApp reminders (patient 2 h, doctor 15 min before)
alter table public.settings
  add column clinic_address text not null default 'R-8/21, Raj Nagar, Ghaziabad - 201002',
  add column facilities text not null default 'Vaccination (children & adults) | General consultation | Health check-ups | Report review | Phone consultation | Prior booking only',
  add column patient_remind_min int not null default 120,
  add column doctor_remind_min int not null default 15;

alter table public.bookings
  add column reminded_patient_at timestamptz,
  add column reminded_doctor_at timestamptz,
  add column remind_error text;

-- bookings whose reminder is due now (IST). Patient reminder is skipped when the booking was confirmed
-- after the reminder time (they just got the confirmation).
create or replace function public.due_reminders()
returns table (id uuid, kind text)
language sql stable security definer set search_path = public as $$
  with s as (select * from settings where id = 1), n as (select ist_now() as now)
  select b.id, 'patient' from bookings b, s, n
   where b.status = 'booked' and b.whatsapp_optin and b.reminded_patient_at is null
     and (b.day + b.slot::time) > n.now
     and (b.day + b.slot::time) - make_interval(mins => s.patient_remind_min) <= n.now
     and (b.confirmed_at at time zone 'Asia/Kolkata') < (b.day + b.slot::time) - make_interval(mins => s.patient_remind_min)
  union all
  select b.id, 'doctor' from bookings b, s, n
   where b.status = 'booked' and b.reminded_doctor_at is null
     and (b.day + b.slot::time) > n.now
     and (b.day + b.slot::time) - make_interval(mins => s.doctor_remind_min) <= n.now
$$;
revoke execute on function public.due_reminders() from public, anon, authenticated;
