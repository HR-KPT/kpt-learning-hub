-- KPT Learning Hub migration 004: least-privilege table ACL hardening
-- Apply only after migrations 001-003 have been reviewed and validated.
-- This migration does not change RLS policies. It removes unnecessary direct
-- table privileges from browser roles; RLS remains the row-level boundary.
-- Test in staging before applying to any production project.

begin;

-- These tables are not currently accessed by the browser application.
-- Keep their existing RLS policies for future implementation, but do not
-- grant direct browser access until their workflows are implemented and tested.
revoke all privileges on table
  public.application_reviews,
  public.badges,
  public.learner_badges,
  public.learning_events,
  public.lesson_progress
from anon, authenticated;

-- Quiz attempts are read-only to signed-in users; inserts are performed by
-- submit_quiz_attempt() (SECURITY DEFINER). No direct browser writes.
revoke all privileges on table public.quiz_attempts from anon, authenticated;
grant select on table public.quiz_attempts to authenticated;

-- Correct answers must never be directly readable or writable by browser roles.
revoke all privileges on table public.quiz_answer_keys from anon, authenticated;

-- Learner progress is the only one of these centralized learning records
-- currently read/upserted by the browser application. RLS limits each row
-- to the learner for INSERT/UPDATE and the authorized audience for SELECT.
revoke all privileges on table public.learner_course_state from anon, authenticated;
grant select, insert, update on table public.learner_course_state to authenticated;

commit;
