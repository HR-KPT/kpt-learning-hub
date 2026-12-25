-- KPT Learning Hub / Supabase production migration draft
-- Apply only to a new Supabase project after review. Test in staging first.
-- Never expose the Supabase service_role key in browser code.

create extension if not exists pgcrypto;

create table if not exists public.departments (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  employee_code text unique,
  display_name text not null,
  department_id uuid references public.departments(id),
  role text not null default 'learner'
    check (role in ('learner','manager','content_editor','hr_admin')),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.courses (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  category text,
  level text,
  estimated_minutes integer check (estimated_minutes is null or estimated_minutes > 0),
  status text not null default 'draft' check (status in ('draft','published','archived')),
  owner_id uuid references public.profiles(id),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.modules (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  description text,
  sort_order integer not null default 0
);

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null references public.modules(id) on delete cascade,
  title text not null,
  content_type text not null default 'text'
    check (content_type in ('text','video','file','interactive','scenario')),
  content jsonb not null default '{}'::jsonb,
  estimated_minutes integer check (estimated_minutes is null or estimated_minutes > 0),
  sort_order integer not null default 0,
  is_required boolean not null default true
);

create table if not exists public.enrollments (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles(id),
  course_id uuid not null references public.courses(id),
  assigned_by uuid references public.profiles(id),
  assigned_at timestamptz not null default now(),
  due_at timestamptz,
  status text not null default 'assigned'
    check (status in ('assigned','in_progress','completed','cancelled')),
  completed_at timestamptz,
  unique (learner_id, course_id)
);

create table if not exists public.lesson_progress (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles(id),
  lesson_id uuid not null references public.lessons(id),
  status text not null default 'not_started'
    check (status in ('not_started','in_progress','completed')),
  time_spent_seconds integer not null default 0 check (time_spent_seconds >= 0),
  last_viewed_at timestamptz,
  completed_at timestamptz,
  unique (learner_id, lesson_id)
);

create table if not exists public.quizzes (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  quiz_type text not null default 'post'
    check (quiz_type in ('pre','module','post','scenario')),
  pass_score numeric(5,2) not null default 70 check (pass_score between 0 and 100),
  -- Store prompts/options only. Never place correct answers in learner-readable JSON.
  questions jsonb not null default '[]'::jsonb,
  is_published boolean not null default false
);

-- Correct answers are private server-side data. Grade attempts in a trusted Edge Function.
create table if not exists public.quiz_answer_keys (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  question_key text not null,
  correct_option integer not null check (correct_option >= 0),
  unique (quiz_id, question_key)
);

create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id),
  learner_id uuid not null references public.profiles(id),
  score numeric(5,2) not null check (score between 0 and 100),
  passed boolean not null,
  answers jsonb not null default '[]'::jsonb,
  started_at timestamptz not null default now(),
  submitted_at timestamptz
);

create table if not exists public.badges (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  criteria jsonb not null default '{}'::jsonb
);

create table if not exists public.learner_badges (
  learner_id uuid not null references public.profiles(id),
  badge_id uuid not null references public.badges(id),
  awarded_at timestamptz not null default now(),
  primary key (learner_id, badge_id)
);

create table if not exists public.learning_events (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles(id),
  course_id uuid references public.courses(id),
  event_type text not null
    check (event_type in ('course_opened','lesson_started','lesson_completed','quiz_submitted','course_completed')),
  event_data jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now()
);

create table if not exists public.application_reviews (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles(id),
  course_id uuid not null references public.courses(id),
  reviewer_id uuid not null references public.profiles(id),
  observed_behavior text not null,
  rating smallint not null check (rating between 1 and 5),
  evidence_note text,
  reviewed_at timestamptz not null default now()
);

create index if not exists idx_modules_course_order on public.modules(course_id, sort_order);
create index if not exists idx_lessons_module_order on public.lessons(module_id, sort_order);
create index if not exists idx_enrollments_learner on public.enrollments(learner_id, status);
create index if not exists idx_progress_learner on public.lesson_progress(learner_id);
create index if not exists idx_attempts_learner_quiz on public.quiz_attempts(learner_id, quiz_id, submitted_at desc);
create index if not exists idx_events_learner_time on public.learning_events(learner_id, occurred_at desc);

-- Security helper functions. SECURITY DEFINER avoids recursive RLS checks on profiles.
create or replace function public.current_app_role()
returns text language sql stable security definer
set search_path = public, auth
as $$
  select role from public.profiles
  where id = auth.uid() and is_active = true
$$;

create or replace function public.is_hr_admin()
returns boolean language sql stable security definer
set search_path = public, auth
as $$
  select coalesce(public.current_app_role() = 'hr_admin', false)
$$;

create or replace function public.can_edit_courses()
returns boolean language sql stable security definer
set search_path = public, auth
as $$
  select coalesce(public.current_app_role() in ('content_editor','hr_admin'), false)
$$;

create or replace function public.shares_department(target_user uuid)
returns boolean language sql stable security definer
set search_path = public, auth
as $$
  select exists (
    select 1 from public.profiles me
    join public.profiles them on them.department_id = me.department_id
    where me.id = auth.uid() and me.is_active
      and them.id = target_user and them.is_active
      and me.department_id is not null
  )
$$;

alter table public.departments enable row level security;
alter table public.profiles enable row level security;
alter table public.courses enable row level security;
alter table public.modules enable row level security;
alter table public.lessons enable row level security;
alter table public.enrollments enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.quizzes enable row level security;
alter table public.quiz_answer_keys enable row level security; -- no client policies
alter table public.quiz_attempts enable row level security;
alter table public.badges enable row level security;
alter table public.learner_badges enable row level security;
alter table public.learning_events enable row level security;
alter table public.application_reviews enable row level security;

-- Departments: authenticated users can see department names; HR administers them.
create policy departments_read on public.departments for select to authenticated using (true);
create policy departments_hr_all on public.departments for all to authenticated
  using (public.is_hr_admin()) with check (public.is_hr_admin());

-- Profiles: self read/update, HR full visibility, managers read their own department.
create policy profiles_read on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_hr_admin()
    or (public.current_app_role() = 'manager' and public.shares_department(id)));
-- No self-service profile update policy: users must not change role, employee code,
-- active status, or department. Route profile changes through HR-controlled workflows.
create policy profiles_hr_all on public.profiles for all to authenticated
  using (public.is_hr_admin()) with check (public.is_hr_admin());

-- Courses and content: published content readable by learners; editors manage content.
create policy courses_read_published on public.courses for select to authenticated
  using (status = 'published' or public.can_edit_courses());
create policy courses_editors_all on public.courses for all to authenticated
  using (public.can_edit_courses()) with check (public.can_edit_courses());

create policy modules_read_visible_course on public.modules for select to authenticated
  using (exists (select 1 from public.courses c where c.id = course_id
    and (c.status = 'published' or public.can_edit_courses())));
create policy modules_editors_all on public.modules for all to authenticated
  using (public.can_edit_courses()) with check (public.can_edit_courses());

create policy lessons_read_visible_course on public.lessons for select to authenticated
  using (exists (select 1 from public.modules m join public.courses c on c.id = m.course_id
    where m.id = module_id and (c.status = 'published' or public.can_edit_courses())));
create policy lessons_editors_all on public.lessons for all to authenticated
  using (public.can_edit_courses()) with check (public.can_edit_courses());

-- Learners see/update their own learning records. HR can report across the company.
create policy enrollments_read on public.enrollments for select to authenticated
  using (learner_id = auth.uid() or public.is_hr_admin()
    or (public.current_app_role() = 'manager' and public.shares_department(learner_id)));
create policy enrollments_hr_manage on public.enrollments for all to authenticated
  using (public.is_hr_admin()) with check (public.is_hr_admin());

create policy progress_read on public.lesson_progress for select to authenticated
  using (learner_id = auth.uid() or public.is_hr_admin()
    or (public.current_app_role() = 'manager' and public.shares_department(learner_id)));
create policy progress_self_insert on public.lesson_progress for insert to authenticated
  with check (learner_id = auth.uid());
create policy progress_self_update on public.lesson_progress for update to authenticated
  using (learner_id = auth.uid()) with check (learner_id = auth.uid());

create policy quizzes_read on public.quizzes for select to authenticated
  using (is_published or public.can_edit_courses());
create policy quizzes_editors_all on public.quizzes for all to authenticated
  using (public.can_edit_courses()) with check (public.can_edit_courses());

create policy attempts_read on public.quiz_attempts for select to authenticated
  using (learner_id = auth.uid() or public.is_hr_admin()
    or (public.current_app_role() = 'manager' and public.shares_department(learner_id)));
-- No client insert/update/delete policy for quiz attempts. A trusted server-side
-- grading endpoint must validate answers, calculate score and write the attempt.
-- This prevents a browser client from submitting an arbitrary score or passed=true.

create policy badges_read on public.badges for select to authenticated using (true);
create policy badges_hr_manage on public.badges for all to authenticated
  using (public.is_hr_admin()) with check (public.is_hr_admin());

create policy learner_badges_read on public.learner_badges for select to authenticated
  using (learner_id = auth.uid() or public.is_hr_admin()
    or (public.current_app_role() = 'manager' and public.shares_department(learner_id)));
create policy learner_badges_hr_manage on public.learner_badges for all to authenticated
  using (public.is_hr_admin()) with check (public.is_hr_admin());

create policy events_read on public.learning_events for select to authenticated
  using (learner_id = auth.uid() or public.is_hr_admin()
    or (public.current_app_role() = 'manager' and public.shares_department(learner_id)));
create policy events_self_insert on public.learning_events for insert to authenticated
  with check (learner_id = auth.uid());

create policy application_reviews_read on public.application_reviews for select to authenticated
  using (learner_id = auth.uid() or reviewer_id = auth.uid() or public.is_hr_admin());
create policy application_reviews_manager_insert on public.application_reviews for insert to authenticated
  with check (reviewer_id = auth.uid()
    and public.current_app_role() in ('manager','hr_admin')
    and public.shares_department(learner_id));
create policy application_reviews_hr_manage on public.application_reviews for all to authenticated
  using (public.is_hr_admin()) with check (public.is_hr_admin());

-- Explicitly grant only the required table privileges; RLS remains the row-level boundary.
grant usage on schema public to authenticated;
grant select on public.departments, public.courses, public.modules, public.lessons, public.quizzes, public.badges to authenticated;
grant select on public.profiles to authenticated;
revoke all on public.quiz_answer_keys from anon, authenticated;
grant select, insert, update on public.lesson_progress to authenticated;
grant select on public.quiz_attempts to authenticated;
grant insert on public.learning_events to authenticated;
grant select on public.enrollments, public.learner_badges, public.application_reviews to authenticated;
grant insert on public.application_reviews to authenticated;
grant insert, update, delete on public.courses, public.modules, public.lessons, public.quizzes, public.badges to authenticated;
grant insert, update, delete on public.departments, public.enrollments, public.learner_badges to authenticated;

-- Quiz grading must run server-side (e.g. Supabase Edge Function with service role).
-- Never return quiz_answer_keys to a browser. Validate score and pass status server-side.
-- IMPORTANT: This is a security-oriented starting point, not a certified audit.
-- Validate policy behavior with separate learner / manager / editor / HR test accounts.
-- Never let users change their own role or employee_code through a self-service profile update.
