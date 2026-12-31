# Deployment & connection checklist

## Current status
- [x] GitHub Pages deployment workflow with structural smoke checks
- [x] Expanded KPT onboarding course content (8 modules)
- [x] Supabase browser client and email/password authentication UI
- [x] Profile-based role UI and HR profile administration for existing Auth users
- [x] SQL migrations for profile bootstrap, manager scope and centralized lesson progress
- [x] Learner lesson progress sync code (requires migrations 001–003 to be applied)
- [ ] Supabase migrations applied and verified in staging
- [ ] Initial HR Admin account provisioned and role assigned
- [ ] Course catalogue/content and training requests moved to shared database
- [ ] Quiz content and private answer keys seeded; secure grading RPC connected to the app
- [ ] Real-browser multi-role acceptance testing
- [ ] Privacy/security, backup and retention review

## Required setup
1. Apply SQL files in this exact order (the repeated `002_` prefix is historical; each path is a distinct migration):
1. `supabase/migrations/001_initial_schema_and_rls.sql`
2. `supabase/migrations/002_auth_roles_catalog.sql`
3. `supabase/migrations/002_auth_profile_bootstrap.sql`
4. `supabase/migrations/002_learning_sync_and_secure_quiz.sql`
5. `supabase/migrations/002_profile_admin_permissions.sql`
6. `supabase/migrations/002_profile_manager_assignment.sql`
7. `supabase/migrations/003_centralized_learning_records.sql`
2. Create an initial HR Admin account in Supabase Authentication, then assign the matching profile role to `hr_admin` from SQL Editor.
3. Add departments and employee profiles. Assign `manager_id` for direct-report reporting.
4. Configure Supabase Auth redirect URLs and approved SMTP settings.
5. Test RLS with separate learner, manager, content editor and HR Admin accounts.

## Current limitations
- Login/authentication and profile data use Supabase, but successful login has not yet been verified against the live KPT Supabase project in this session.
- Lesson progress synchronization is implemented but will not work until migrations are applied.
- Course catalogue, lesson content, course authoring, training requests and training evaluations remain local to each browser.
- Assessment results are still browser-scored and local. They are not suitable as official training records. The secure grading RPC in migration 002 requires course/quiz/answer-key seeding and app integration.
- The report and CSV exports currently reflect browser-local assessment records, not a company-wide centralized reporting dataset. The report UI must label this scope accurately.
- Build/deploy success does not prove browser functionality. Real-browser tests are still required.

## Privacy and rollout
Use synthetic names and departments in the public prototype. Production employee data requires company approval, role-based access validation, retention rules, backups and a documented purpose. Never expose Supabase service_role keys or other secrets in browser code or a public repository.
