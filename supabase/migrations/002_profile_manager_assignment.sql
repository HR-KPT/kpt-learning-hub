-- Add direct manager relationship to employee profiles.
-- Safe to apply once to the existing Supabase project.
alter table public.profiles
  add column if not exists manager_id uuid references public.profiles(id) on delete set null;

create index if not exists idx_profiles_manager_id
  on public.profiles(manager_id);

-- HR Admin retains profile-management access through the existing RLS policy.
