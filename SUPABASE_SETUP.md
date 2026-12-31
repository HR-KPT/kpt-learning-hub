# Supabase setup guide — KPT Learning Hub

This guide helps the KPT project owner create a Supabase project and prepare it for a controlled pilot.

## 1. Create the Supabase account and project

1. Open https://supabase.com/dashboard and sign in or create an account.
2. Create/select an organization that KPT is authorized to use. Prefer a company-controlled email and ensure at least two trusted company administrators have appropriate access.
3. Click **New project**.
4. Project name: `kpt-learning-hub`.
5. Choose a strong, unique database password. Save it in the company's approved password manager. Do not send it in chat or commit it to GitHub.
6. Region: choose **Southeast Asia (Singapore)** for a user base mainly in Vietnam, subject to KPT's data residency and vendor review. Region cannot be changed in-place; migration to a new project is required.
7. Select the plan after checking current limits/pricing and KPT procurement approval. A free-tier project is suitable only for a controlled prototype, not an assumption of production availability or SLA.
8. Create the project and wait until provisioning completes.

## 2. Run the database migrations

1. Open the project and go to **SQL Editor**.
2. Review the SQL with the technical owner/security reviewer before execution. These scripts are a draft baseline, not a completed security audit.
3. In a staging project, run each file below as a separate query, in this exact order. The repeated `002_` prefix is historical; select each file by its full path:
   1. `supabase/migrations/001_initial_schema_and_rls.sql`
   2. `supabase/migrations/002_auth_roles_catalog.sql`
   3. `supabase/migrations/002_auth_profile_bootstrap.sql`
   4. `supabase/migrations/002_learning_sync_and_secure_quiz.sql`
   5. `supabase/migrations/002_profile_admin_permissions.sql`
   6. `supabase/migrations/002_profile_manager_assignment.sql`
   7. `supabase/migrations/003_centralized_learning_records.sql`
   8. `supabase/migrations/004_least_privilege_table_acl.sql`
4. Check every query for errors. Verify the tables, policies, functions, triggers and effective table privileges in Supabase before testing the app.
5. Migration 004 removes unnecessary direct table privileges from `anon` and `authenticated` on learning tables that the current browser app does not use, makes quiz attempts read-only for authenticated users, protects quiz answer keys, and grants the minimum required access to `learner_course_state`. It does not modify RLS policies. Test it in staging first; do not assume it has been applied to an existing project.

Do not run the initial schema against a database containing existing business data without a reviewed migration and recovery plan.

## 3. Get the browser connection details

1. In the Supabase project, open **Connect** or **Settings → API Keys**.
2. Copy the **Project URL**.
3. Copy the **Publishable key** (starts with `sb_publishable_`). Some older projects may show the legacy `anon` key.
4. Keep these values in your local environment configuration. The publishable key may be present in a browser app, but it is not a substitute for Row Level Security.
5. Never copy a **Secret key** (starts with `sb_secret_`) or legacy `service_role` key into frontend code, GitHub, or chat. These keys bypass RLS and belong only in trusted server-side services.

## 4. Do not onboard real employees yet

Before loading any employee data:
- Complete an RLS test with separate accounts for learner, manager, content editor, and HR admin.
- Ensure users cannot change their own role, employee code, active status, or department.
- Implement trusted server-side quiz grading; do not send answer keys to browsers.
- Review privacy, data retention, backups, incident response, vendor terms, and access ownership.
- Obtain KPT approval for the selected region and data processing arrangements.
- Review HR policy course content for current legal and internal-policy accuracy.

## 5. What to send back to the developer/assistant

Share only:
- Project URL
- Publishable key (or legacy anon key if that is all the dashboard provides)
- Confirmation that the migration ran successfully, plus any error text with secrets removed

Do not share:
- Database password
- Secret key / service_role key
- Supabase account password or one-time login codes
- Employee personal data

## Current implementation status

The current GitHub Pages app includes Supabase email/password authentication and profile-based role UI. It directly reads/writes `profiles` for HR profile administration and reads/upserts `learner_course_state` for learner progress. Course catalogue/content, training requests/evaluations, assessment scoring/history, badges and reports still use browser-local data. The secure quiz grading RPC exists but is not yet integrated with seeded quizzes and private answer keys. Do not describe the app as a complete multi-user learning system or production-ready until the remaining database-backed workflows, real-browser role tests, privacy review, backups and recovery checks are complete.

Official references:
- https://supabase.com/docs/guides/getting-started/quickstarts/reactjs
- https://supabase.com/docs/guides/getting-started/api-keys
- https://supabase.com/docs/guides/platform/regions
