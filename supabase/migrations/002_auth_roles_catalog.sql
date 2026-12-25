-- KPT Learning Hub / Migration 002
-- Apply AFTER 001 in Supabase SQL Editor. Test with synthetic accounts first.
alter table public.courses
  add column if not exists course_code text,
  add column if not exists version text not null default '1.0',
  add column if not exists learning_objectives jsonb not null default '[]'::jsonb,
  add column if not exists target_audience text,
  add column if not exists is_mandatory boolean not null default false;
create unique index if not exists idx_courses_course_code_unique on public.courses(course_code) where course_code is not null;
alter table public.modules add column if not exists learning_objectives jsonb not null default '[]'::jsonb;
alter table public.quizzes add column if not exists version text not null default '1.0';
alter table public.profiles add column if not exists manager_id uuid references public.profiles(id) on delete set null;
create index if not exists idx_profiles_manager on public.profiles(manager_id);
create index if not exists idx_profiles_department on public.profiles(department_id);

create or replace function public.is_manager_of(target_user uuid)
returns boolean language sql stable security definer set search_path = public, auth
as $$
  select exists (select 1 from public.profiles employee
    where employee.id = target_user and employee.manager_id = auth.uid() and employee.is_active = true)
$$;

drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated
using (id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(id)));

drop policy if exists enrollments_read on public.enrollments;
create policy enrollments_read on public.enrollments for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id)));

drop policy if exists progress_read on public.lesson_progress;
create policy progress_read on public.lesson_progress for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id)));

drop policy if exists attempts_read on public.quiz_attempts;
create policy attempts_read on public.quiz_attempts for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id)));

drop policy if exists learner_badges_read on public.learner_badges;
create policy learner_badges_read on public.learner_badges for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id)));

drop policy if exists events_read on public.learning_events;
create policy events_read on public.learning_events for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id)));

drop policy if exists application_reviews_read on public.application_reviews;
create policy application_reviews_read on public.application_reviews for select to authenticated
using (learner_id = auth.uid() or reviewer_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id)));

drop policy if exists application_reviews_manager_insert on public.application_reviews;
create policy application_reviews_manager_insert on public.application_reviews for insert to authenticated
with check (reviewer_id = auth.uid() and (public.is_hr_admin()
  or (public.current_app_role() = 'manager' and public.is_manager_of(learner_id))));

-- New users receive learner access only. Elevated roles are assigned by HR.
create or replace function public.handle_new_auth_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, display_name, role, is_active)
  values (new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
      nullif(split_part(coalesce(new.email, ''), '@', 1), ''), 'New learner'),
    'learner', true)
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created_kpt on auth.users;
create trigger on_auth_user_created_kpt after insert on auth.users
for each row execute procedure public.handle_new_auth_user();

insert into public.profiles (id, display_name, role, is_active)
select u.id,
  coalesce(nullif(trim(u.raw_user_meta_data ->> 'display_name'), ''),
    nullif(split_part(coalesce(u.email, ''), '@', 1), ''), 'New learner'),
  'learner', true
from auth.users u left join public.profiles p on p.id = u.id
where p.id is null on conflict (id) do nothing;

create index if not exists idx_courses_status_category on public.courses(status, category);
create index if not exists idx_quizzes_course_type on public.quizzes(course_id, quiz_type);

-- Disable public sign-ups; invite users through HR. Assign hr_admin/manager only
-- from a trusted admin channel. Populate manager_id for direct reports.
-- Never expose the service_role key in browser code.
