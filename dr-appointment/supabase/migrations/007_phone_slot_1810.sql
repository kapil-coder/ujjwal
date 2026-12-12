-- v1.5.1 · 12 Dec 2026 · Phone slot 18:15 -> 18:10 so the call (20 min) ends at 18:30, when the first clinic slot starts. No overlap.
-- No patient had booked 18:15. Auto-holds on that slot move with it. Token number stays the same (2nd phone slot).
update public.settings set phone_times = array_replace(phone_times, '18:15', '18:10'), updated_at = now() where id = 1;
update public.autoholds set slot = '18:10' where ctype = 'P' and slot = '18:15';
