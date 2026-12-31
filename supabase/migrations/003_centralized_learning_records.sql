-- KPT Learning Hub migration 003: centralized learner lesson progress
-- Apply after migrations 001, 002_auth_profile_bootstrap and 002_learning_sync_and_secure_quiz.
-- Assessment scores are intentionally NOT client-writable; use submit_quiz_attempt RPC
-- after quizzes and answer keys have been seeded server-side.

create table if not exists public.learner_course_state (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles(id) on delete cascade,
  course_key text not null,
  completed_lesson_indices integer[] not null default '{}',
  latest_score numeric(5,2),
  updated_at timestamptz not null default now(),
  unique (learner_id, course_key)
);
create index if not exists idx_learner_course_state_user on public.learner_course_state(learner_id);

alter table public.learner_course_state enable row level security;
drop policy if exists learner_course_state_read on public.learner_course_state;
create policy learner_course_state_read on public.learner_course_state for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));
drop policy if exists learner_course_state_insert on public.learner_course_state;
create policy learner_course_state_insert on public.learner_course_state for insert to authenticated
with check (learner_id = auth.uid());
drop policy if exists learner_course_state_update on public.learner_course_state;
create policy learner_course_state_update on public.learner_course_state for update to authenticated
using (learner_id = auth.uid()) with check (learner_id = auth.uid());
grant select, insert, update on public.learner_course_state to authenticated;
