-- v1.2.1 · reminders stay off until Meta approves the reminder templates
alter table public.settings add column reminders_enabled boolean not null default false;
