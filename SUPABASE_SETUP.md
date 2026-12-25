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

## 2. Run the database migration

1. Open the new project.
2. In the left navigation, open **SQL Editor**.
3. In GitHub, open `supabase/migrations/001_initial_schema_and_rls.sql`.
4. Copy the complete SQL file into a new SQL Editor query.
5. Review it with the technical owner/security reviewer before execution. The file is a draft baseline, not a completed security audit.
6. Run it in the new, empty project.
7. Check the SQL Editor result for errors. Then open **Table Editor** and verify the tables exist.

Do not run this migration against a database that already contains production data without a migration/recovery plan.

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

The GitHub repository contains the schema and RLS draft. The current `index.html` is still a localStorage prototype and does not yet connect to Supabase. Do not describe the app as multi-user or production-ready until the frontend authentication, database adapter, server-side grading, deployment and security tests are complete.

Official references:
- https://supabase.com/docs/guides/getting-started/quickstarts/reactjs
- https://supabase.com/docs/guides/getting-started/api-keys
- https://supabase.com/docs/guides/platform/regions
