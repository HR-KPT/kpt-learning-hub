# KPT Learning Hub — Supabase connection runbook

## Project connection values

- Project URL: `https://pwcrcydizapkjmarnxpr.supabase.co`
- REST API base URL: `https://pwcrcydizapkjmarnxpr.supabase.co/rest/v1/`
- Publishable key: copy the complete `sb_publishable_...` value from **Settings → API Keys → Publishable key**.
- Secret key: **never** put it in browser code, GitHub, chat, or a public repository.

The project URL is the origin only. Do not append `/rest/v1/` when passing it to `createClient()`.

## Current checkpoint from the setup screenshots

- Supabase project: `kpt-learning-hub`
- A profile row was visible for the HR Admin account, with role `hr_admin` and `is_active = true`.
- Data API was enabled.
- Data API → Settings showed **0 of 14 tables exposed**. This is why REST table endpoints are not yet available.
- The SQL Editor screenshot showed a query error caused by the Logs query interface; switching to the Database SQL Editor and running a plain SELECT returned the profile row.

## Safe next steps in Supabase

1. In **Settings → API Keys**, copy the complete **Publishable key**. Do not reveal or copy the Secret key.
2. In **Integrations → Data API → Settings**, keep the `public` schema exposed.
3. Expose only the application tables after checking that RLS is enabled and the policies below exist. Do not expose `quiz_answer_keys`.
4. Keep the `anon` role without table privileges. The app must authenticate users; RLS policies target `authenticated`.
5. Run the verification SQL below in **SQL Editor → Database**.

Recommended exposed tables (13): `departments`, `profiles`, `courses`, `modules`, `lessons`, `enrollments`, `lesson_progress`, `quizzes`, `quiz_attempts`, `badges`, `learner_badges`, `learning_events`, `application_reviews`.

Do **not** expose `quiz_answer_keys`. Correct answers must remain server-side and grading must be implemented in a trusted Edge Function.

## Verification SQL

```sql
-- 1) Confirm expected tables exist and RLS is enabled.
select schemaname, tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

-- 2) Review all policies.
select schemaname, tablename, policyname, roles, cmd, qual, with_check
from pg_policies
where schemaname = 'public'
order by tablename, policyname;

-- 3) Confirm the current HR profile (run using the exact Auth UID).
select id, display_name, role, is_active
from public.profiles
where id = 'PASTE_AUTH_USER_UID_HERE';

-- 4) Check that the private answer-key table has RLS enabled.
select c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname = 'quiz_answer_keys';
```

## Frontend connection

The repository now contains `supabase/config.js` as a safe configuration placeholder. Add the complete Publishable key there only after confirming the repository is intentionally public and the RLS policies have been tested. A publishable key is designed for browser use; it is not a substitute for RLS.

Never add a value beginning with `sb_secret_` or any legacy `service_role` key to frontend files.

## Important security review before employee pilot

The SQL migration is a starting point, not a certified security review. Before using real employee records:
- Test learner A cannot read learner B's profile, progress, attempts, enrollment, or reviews.
- Test manager scope against the approved manager/department model.
- Test content editor cannot grant themselves HR Admin privileges.
- Provision profiles and assign roles through an HR-controlled trusted workflow; never let users self-select their role.
- Implement server-side quiz grading; browsers must never receive answer keys or submit arbitrary scores.
- Review data retention, backups, account deactivation, privacy notice, and company approval.

Until these tests pass, use synthetic data only.
