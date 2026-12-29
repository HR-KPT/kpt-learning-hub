-- KPT Learning Hub / migration 002
-- Add stable keys for syncing the current front-end course catalogue and
-- provide server-side quiz grading. Review and test in Supabase staging first.

alter table public.courses
  add column if not exists external_key text;
alter table public.lessons
  add column if not exists external_key text;
alter table public.quizzes
  add column if not exists external_key text;

create unique index if not exists courses_external_key_uidx
  on public.courses(external_key) where external_key is not null;
create unique index if not exists lessons_external_key_uidx
  on public.lessons(external_key) where external_key is not null;
create unique index if not exists quizzes_external_key_uidx
  on public.quizzes(external_key) where external_key is not null;

-- Keep answer keys private. The browser can submit question_key -> selected option,
-- but cannot read the correct options or insert an arbitrary score.
revoke all on public.quiz_answer_keys from anon, authenticated;
revoke insert, update, delete on public.quiz_attempts from anon, authenticated;
grant select on public.quiz_attempts to authenticated;

create or replace function public.submit_quiz_attempt(
  p_quiz_id uuid,
  p_answers jsonb
)
returns table (
  attempt_id uuid,
  score numeric,
  correct_count integer,
  total_count integer,
  passed boolean,
  submitted_at timestamptz
)
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_uid uuid := auth.uid();
  v_total integer;
  v_correct integer;
  v_score numeric(5,2);
  v_pass_score numeric(5,2);
  v_attempt_id uuid;
  v_submitted_at timestamptz := now();
begin
  if v_uid is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  if not exists (
    select 1 from public.profiles p
    where p.id = v_uid and p.is_active = true
  ) then
    raise exception 'Active employee profile required' using errcode = '42501';
  end if;

  if jsonb_typeof(p_answers) <> 'object' then
    raise exception 'Answers must be a JSON object' using errcode = '22023';
  end if;

  select q.pass_score, jsonb_array_length(q.questions)
    into v_pass_score, v_total
  from public.quizzes q
  where q.id = p_quiz_id and q.is_published = true;

  if not found then
    raise exception 'Published quiz not found' using errcode = 'P0002';
  end if;

  if v_total is null or v_total < 1 then
    raise exception 'Quiz has no questions' using errcode = '22023';
  end if;

  select count(*)::integer
    into v_correct
  from public.quiz_answer_keys k
  where k.quiz_id = p_quiz_id
    and (p_answers ->> k.question_key) ~ '^[0-9]+$'
    and (p_answers ->> k.question_key)::integer = k.correct_option;

  if (select count(*) from public.quiz_answer_keys k where k.quiz_id = p_quiz_id) <> v_total then
    raise exception 'Quiz answer key is incomplete' using errcode = '23514';
  end if;

  v_score := round((v_correct::numeric / v_total::numeric) * 100, 2);

  insert into public.quiz_attempts (
    quiz_id, learner_id, score, passed, answers, started_at, submitted_at
  ) values (
    p_quiz_id, v_uid, v_score, v_score >= v_pass_score, p_answers, v_submitted_at, v_submitted_at
  ) returning id into v_attempt_id;

  insert into public.learning_events (learner_id, course_id, event_type, event_data)
  select v_uid, q.course_id, 'quiz_submitted',
    jsonb_build_object('quiz_id', p_quiz_id, 'score', v_score, 'passed', v_score >= v_pass_score)
  from public.quizzes q where q.id = p_quiz_id;

  return query select v_attempt_id, v_score, v_correct, v_total,
    v_score >= v_pass_score, v_submitted_at;
end;
$$;

revoke all on function public.submit_quiz_attempt(uuid, jsonb) from public, anon;
grant execute on function public.submit_quiz_attempt(uuid, jsonb) to authenticated;

-- No direct browser writes to scores. Only the grading function above can create attempts.
