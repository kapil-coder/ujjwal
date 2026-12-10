-- v1.0.0 · tighten function grants, let a patient release their own hold
revoke execute on function public.is_admin() from public, anon;
revoke execute on function public.ist_now() from public, anon, authenticated;
grant execute on function public.is_admin() to authenticated;

create or replace function public.release_hold(p_hold uuid) returns void
language sql security definer set search_path = public as $$
  update bookings set status = 'expired' where id = p_hold and status = 'held'
$$;
revoke execute on function public.release_hold(uuid) from public;
grant execute on function public.release_hold(uuid) to anon, authenticated;
