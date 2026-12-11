-- v1.3.1 · 11 Dec 2026
-- 1) Two more phone consultation slots: 17:50 and 18:15 (IST).
-- 2) Token guard: tokens are numbered by slot position. Adding earlier slots shifts the numbers,
--    so a new booking could repeat a token already given out. If that number is taken that day,
--    use the next free number after the last slot.
update public.settings
   set phone_times = (select array_agg(distinct t order by t) from unnest(phone_times || array['17:50','18:15']) t),
       updated_at = now()
 where id = 1;

create or replace function public.hold_slot(p_day date, p_ctype text, p_slot text, p_name text, p_mobile text,
  p_age integer default null, p_visit text default null, p_complaint text default null, p_optin boolean default true)
returns json language plpgsql security definer set search_path to 'public' as $function$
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
  if exists (select 1 from bookings where token = tok and status in ('booked','held')) then
    idx := greatest(coalesce(array_length(case when p_ctype = 'C' then s.clinic_times else s.phone_times end, 1), 0), idx);
    loop
      idx := idx + 1;
      tok := 'NS-' || p_ctype || to_char(p_day, 'MMDD') || '-' || lpad(idx::text, 2, '0');
      exit when not exists (select 1 from bookings where token = tok and status in ('booked','held'));
    end loop;
  end if;
  amt := case when p_ctype = 'C' then s.clinic_fee else s.phone_fee end;
  insert into bookings (token, day, ctype, slot, status, hold_expires, patient_name, mobile, age, visit_type, complaint, whatsapp_optin)
  values (tok, p_day, p_ctype, p_slot, 'held', now() + interval '10 minutes', p_name, p_mobile, p_age,
          left(p_visit, 40), left(p_complaint, 500), coalesce(p_optin, true))
  returning id into bid;
  return json_build_object('hold_id', bid, 'token', tok, 'amount', amt, 'upi_id', s.upi_id, 'upi_name', s.upi_name,
                           'expires_in', 600);
exception when unique_violation then
  raise exception 'Sorry, this slot was just taken. Please pick another.';
end $function$;
