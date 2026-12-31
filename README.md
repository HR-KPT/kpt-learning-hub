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
Run each SQL file in the following explicit order in a staging project. The repeated `002_` filename prefix is historical; these are separate files and must be selected by their full path:
1. `supabase/migrations/001_initial_schema_and_rls.sql`
2. `supabase/migrations/002_auth_roles_catalog.sql`
3. `supabase/migrations/002_auth_profile_bootstrap.sql`
4. `supabase/migrations/002_learning_sync_and_secure_quiz.sql`
5. `supabase/migrations/002_profile_admin_permissions.sql`
6. `supabase/migrations/002_profile_manager_assignment.sql`
7. `supabase/migrations/003_centralized_learning_records.sql`

Then:
- Configure Authentication email confirmation, password recovery redirect URLs and an approved SMTP provider.
- Create the initial HR Admin Auth user and assign `profiles.role = 'hr_admin'` from the Supabase SQL Editor (never from browser code).
- Add departments and employee profiles; assign manager_id for direct-report scope.
- Test with separate learner, manager, content editor and HR Admin accounts.
- Seed courses, quizzes and private answer keys before enabling secure quiz grading through `submit_quiz_attempt`.

## Data and security boundaries
- Supabase Auth and profile/role data are cloud-backed.
- Lesson completion progress is cloud-backed only after migration 003 is applied.
- Course catalogue/content and training requests/evaluations remain browser-local in this build.
- Assessment scoring/history still runs locally in the browser. Do not use these scores as official HR assessment evidence. The secure server-side grading RPC exists in migration 002 but has not yet been connected to the current course content and answer keys.
- Reports and CSV exports currently use browser-local learning records; they are not company-wide reports, even when the user is signed in.
- The public GitHub Pages URL and repository must use synthetic data only. Do not upload employee personal data, confidential documents, passwords or service-role keys.

## Production acceptance gates
1. Apply and validate migrations in staging.
2. Seed approved course content and answer keys; connect quiz submissions to the secure grading RPC.
3. Move course authoring, assignments and training management to database-backed services.
4. Test RLS isolation and manager scope using separate accounts.
5. Test login, password reset, disabled accounts, mobile layout, progress sync and report exports in a real browser.
6. Complete privacy, retention, backup/restore and hosting/security review before a real employee pilot.
