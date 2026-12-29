-- KPT Learning Hub: HR profile administration fix
-- Apply this migration in Supabase SQL Editor.
-- RLS policies remain the authorization boundary; only HR Admin can manage profiles.

alter table public.profiles
  add column if not exists manager_id uuid
  references public.profiles(id) on delete set null;

grant select, insert, update, delete on public.profiles to authenticated;

-- Existing profiles_read and profiles_hr_all policies from migration 001
-- continue to restrict which rows authenticated users may read or modify.
