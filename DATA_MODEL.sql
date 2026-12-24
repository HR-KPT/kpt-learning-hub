-- Draft production data model only. Review and adapt before deploying.
create table departments (
  id uuid primary key default gen_random_uuid(),
  name text not null unique
);

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  employee_code text unique,
  display_name text not null,
  department_id uuid references departments(id),
  role text not null default 'learner' check (role in ('learner','manager','content_editor','hr_admin')),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table courses (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  category text,
  level text,
  estimated_minutes integer,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  owner_id uuid references profiles(id),
  published_at timestamptz,
  created_at timestamptz not null default now()
);

create table modules (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references courses(id) on delete cascade,
  title text not null,
  sort_order integer not null default 0
);

create table lessons (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null references modules(id) on delete cascade,
  title text not null,
  content_type text not null default 'text',
  content jsonb not null default '{}'::jsonb,
  sort_order integer not null default 0
);

create table enrollments (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references profiles(id),
  course_id uuid not null references courses(id),
  assigned_at timestamptz not null default now(),
  due_at timestamptz,
  status text not null default 'assigned' check (status in ('assigned','in_progress','completed','cancelled')),
  unique (learner_id, course_id)
);

create table lesson_progress (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references profiles(id),
  lesson_id uuid not null references lessons(id),
  status text not null default 'not_started' check (status in ('not_started','in_progress','completed')),
  time_spent_seconds integer not null default 0,
  completed_at timestamptz,
  unique (learner_id, lesson_id)
);

create table quizzes (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references courses(id) on delete cascade,
  title text not null,
  pass_score numeric(5,2) not null default 70,
  questions jsonb not null default '[]'::jsonb
);

create table quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references quizzes(id),
  learner_id uuid not null references profiles(id),
  score numeric(5,2) not null,
  passed boolean not null,
  answers jsonb not null default '[]'::jsonb,
  started_at timestamptz not null default now(),
  submitted_at timestamptz
);

create table badges (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  criteria jsonb not null default '{}'::jsonb
);

create table learner_badges (
  learner_id uuid not null references profiles(id),
  badge_id uuid not null references badges(id),
  awarded_at timestamptz not null default now(),
  primary key (learner_id, badge_id)
);

-- Production rollout must add and test Row Level Security policies for every table.
-- Do not expose service-role keys in a browser app.
