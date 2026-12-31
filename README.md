# KPT Learning Hub

Internal learning platform for KPT Group. The current GitHub Pages build is a controlled pilot/prototype, not yet approved for production employee records.

## Current capabilities
- KPT onboarding course with 8 expanded learning modules and practice activities.
- Supabase email/password authentication and password recovery UI.
- Supabase profile-based roles: HR Admin, Manager, Content Editor and Learner.
- HR profile administration for existing Supabase Auth users.
- Learner lesson progress can be synchronized to Supabase after the database migrations are applied.
- Local lesson practice, quiz scoring, assessment history, badges, and training request/dashboard features.
- CSV export for locally stored assessment/training data.
- GitHub Actions structural smoke checks before GitHub Pages deployment.

## Supabase setup order
Run each SQL file in this exact order in a staging project. The repeated `002_` filename prefix is historical; select files by their full path:
1. `supabase/migrations/001_initial_schema_and_rls.sql`
2. `supabase/migrations/002_auth_roles_catalog.sql`
3. `supabase/migrations/002_auth_profile_bootstrap.sql`
4. `supabase/migrations/002_learning_sync_and_secure_quiz.sql`
5. `supabase/migrations/002_profile_admin_permissions.sql`
6. `supabase/migrations/002_profile_manager_assignment.sql`
7. `supabase/migrations/003_centralized_learning_records.sql`
8. `supabase/migrations/004_least_privilege_table_acl.sql`

Migration 004 removes direct browser-role table privileges from learning tables whose workflows are not yet connected, keeps quiz attempts read-only for authenticated users, protects answer keys, and grants the minimum required access to `learner_course_state`. It does not change RLS policies. Test it in staging first; do not assume it has been applied to the current Supabase project.

Then:
- Configure Authentication email confirmation, password recovery redirect URLs and an approved SMTP provider.
- Create the initial HR Admin Auth user and assign `profiles.role = 'hr_admin'` from the Supabase SQL Editor (never from browser code).
- Add departments and employee profiles; assign manager_id for direct-report scope.
- Test with separate learner, manager, content editor and HR Admin accounts.

## Data and security boundaries
- Supabase Auth and profile/role data are cloud-backed.
- Lesson completion progress is cloud-backed only after migration 003 is applied.
- The current browser app directly accesses Supabase `profiles` and `learner_course_state`; it does not currently call `application_reviews`, `badges`, `learner_badges`, `learning_events`, `lesson_progress`, `quiz_attempts`, or `quiz_answer_keys`.
- Course catalogue/content, training requests/evaluations, assessment scoring/history, badges and reports still use browser-local data.
- The secure quiz grading RPC exists but is not yet integrated with the current course content and answer keys. Do not use local assessment scores as official HR assessment evidence.
- Reports and CSV exports currently use browser-local learning records; they are not company-wide reports, even when the user is signed in.
- The public GitHub Pages URL and repository must use synthetic data only. Do not upload employee personal data, confidential documents, passwords or service-role keys.

## Production acceptance gates
1. Apply and validate migrations in staging, including migration 004 least-privilege ACL hardening.
2. Seed approved course content and answer keys; connect quiz submissions to the secure grading RPC.
3. Move course authoring, assignments and training management to database-backed services.
4. Test RLS isolation and manager scope using separate accounts; verify effective table privileges independently from RLS.
5. Test login, password reset, disabled accounts, mobile layout, progress sync and report exports in a real browser.
6. Complete privacy, retention, backup/restore and hosting/security review before a real employee pilot.
