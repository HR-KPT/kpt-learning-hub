-- KPT Learning Hub migration 003: centralized learner progress and assessment history
-- Apply after migrations 001 and 002 in Supabase SQL Editor.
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

create table if not exists public.learner_assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles(id) on delete cascade,
  attempt_key text not null,
  course_key text not null,
  course_title text not null,
  category text,
  assessment_type text not null check (assessment_type in ('pre','post','final','module')),
  score numeric(5,2) not null check (score between 0 and 100),
  correct_count integer not null default 0 check (correct_count >= 0),
  total_questions integer not null default 0 check (total_questions >= 0),
  duration_seconds integer check (duration_seconds is null or duration_seconds >= 0),
  answer_details jsonb not null default '[]'::jsonb,
  submitted_at timestamptz not null default now(),
  unique (learner_id, attempt_key)
);
create index if not exists idx_learner_assessments_user_date
  on public.learner_assessment_attempts(learner_id, submitted_at desc);

alter table public.learner_course_state enable row level security;
alter table public.learner_assessment_attempts enable row level security;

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

drop policy if exists learner_assessments_read on public.learner_assessment_attempts;
create policy learner_assessments_read on public.learner_assessment_attempts for select to authenticated
using (learner_id = auth.uid() or public.is_hr_admin()
  or (public.current_app_role()='manager' and public.manages_user(learner_id)));

drop policy if exists learner_assessments_insert on public.learner_assessment_attempts;
create policy learner_assessments_insert on public.learner_assessment_attempts for insert to authenticated
with check (learner_id = auth.uid());

grant select, insert, update on public.learner_course_state to authenticated;
grant select, insert on public.learner_assessment_attempts to authenticated;
