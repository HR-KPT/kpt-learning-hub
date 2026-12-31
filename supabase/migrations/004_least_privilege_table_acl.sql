-- KPT Learning Hub migration 004: least-privilege table ACL hardening
-- Apply after migration 003. Review and test in staging before production.
-- RLS policies remain the row-level authorization boundary.
begin;
-- Not yet used by the browser application. Keep RLS policies for future
-- server-backed workflows, but remove direct browser-role table privileges.
revoke all privileges on table
  public.application_reviews, public.badges, public.learner_badges,
  public.learning_events, public.lesson_progress
from anon, authenticated;
-- Quiz attempts are read-only to signed-in users. New attempts are inserted
-- by the SECURITY DEFINER submit_quiz_attempt() RPC.
revoke all privileges on table public.quiz_attempts from anon, authenticated;
grant select on table public.quiz_attempts to authenticated;
-- Answer keys must not be accessible directly from the browser.
revoke all privileges on table public.quiz_answer_keys from anon, authenticated;
-- The app syncs only lesson-completion state, never latest_score.
revoke all privileges on table public.learner_course_state from anon, authenticated;
grant select on table public.learner_course_state to authenticated;
grant insert (learner_id, course_key, completed_lesson_indices, updated_at)
  on table public.learner_course_state to authenticated;
grant update (completed_lesson_indices, updated_at)
  on table public.learner_course_state to authenticated;
commit;
