-- KPT Learning Hub migration 002
-- Apply in Supabase SQL Editor after migration 001.

alter table public.profiles
  add column if not exists manager_id uuid references public.profiles(id);
create index if not exists idx_profiles_manager on public.profiles(manager_id);

create or replace function public.handle_new_auth_user()
returns trigger language plpgsql security definer
set search_path = public, auth
as $$
begin
  insert into public.profiles (id, display_name, role, is_active)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'display_name'), ''), split_part(new.email, '@', 1), 'KPT Learner'),
    'learner', true
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_kpt_profile on auth.users;
create trigger on_auth_user_created_kpt_profile
after insert on auth.users
for each row execute procedure public.handle_new_auth_user();

insert into public.profiles (id, display_name, role, is_active)
select u.id,
  coalesce(nullif(trim(u.raw_user_meta_data->>'display_name'), ''), split_part(u.email, '@', 1), 'KPT Learner'),
  'learner', true
from auth.users u
left join public.profiles p on p.id=u.id
where p.id is null
on conflict (id) do nothing;

create or replace function public.manages_user(target_user uuid)
returns boolean language sql stable security definer
set search_path = public, auth
as $$
  select exists (
    select 1 from public.profiles employee
    where employee.id=target_user and employee.manager_id=auth.uid() and employee.is_active=true
  )
$$;

drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated
using (id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(id)));

drop policy if exists enrollments_read on public.enrollments;
create policy enrollments_read on public.enrollments for select to authenticated
using (learner_id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));

drop policy if exists progress_read on public.lesson_progress;
create policy progress_read on public.lesson_progress for select to authenticated
using (learner_id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));

drop policy if exists attempts_read on public.quiz_attempts;
create policy attempts_read on public.quiz_attempts for select to authenticated
using (learner_id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));

drop policy if exists learner_badges_read on public.learner_badges;
create policy learner_badges_read on public.learner_badges for select to authenticated
using (learner_id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));

drop policy if exists events_read on public.learning_events;
create policy events_read on public.learning_events for select to authenticated
using (learner_id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));

drop policy if exists application_reviews_read on public.application_reviews;
create policy application_reviews_read on public.application_reviews for select to authenticated
using (learner_id=auth.uid() or reviewer_id=auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));
