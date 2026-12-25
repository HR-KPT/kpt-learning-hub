# KPT Learning Hub — Supabase rollout (Migration 002)

## What this migration changes
- Adds course catalogue metadata: course code, version, learning objectives, target audience and mandatory flag.
- Adds a direct manager relationship (profiles.manager_id).
- Changes manager visibility from everyone in the same department to direct reports only.
- Automatically creates a learner profile when a Supabase Auth user is created.
- Backfills profiles for existing Auth users who do not yet have one.

## Safe rollout order
1. Use synthetic accounts only.
2. In Supabase SQL Editor, confirm Migration 001 has been applied successfully.
3. Run supabase/migrations/002_auth_roles_catalog.sql.
4. In Supabase Authentication settings, disable public sign-ups. HR should invite users.
5. Create test users for HR, manager, and learner.
6. In Table Editor, update test profiles:
   - HR: role = hr_admin
   - Manager: role = manager
   - Learner: role = learner
   - For each learner, set manager_id to their manager's profile UUID.
   - Set department_id consistently.
7. Test with separate browser sessions/accounts:
   - Learner can read own profile, enrollments, progress and quiz attempts only.
   - Manager can read direct reports only, not every employee in the department.
   - HR can read and administer company-wide learning records.
   - Learner cannot change own role, employee code, active state or manager.
8. Only after these checks, connect the front end to authenticated Supabase data.

## Role map
| Application role | Supabase profile role | Access intent |
|---|---|---|
| HR | hr_admin | Company-wide administration and reporting |
| Manager | manager | Read assigned direct reports and submit application reviews for them |
| Learner | learner | Own learning records and published courses |
| Content editor (optional) | content_editor | Course authoring only; no company-wide HR access |

## Important notes
- This migration does not create user accounts or grant HR/manager roles automatically.
- The first HR administrator must be assigned manually in a trusted Supabase administrative session after their Auth user exists.
- Never expose the Supabase service_role key in GitHub Pages or browser code.
- Do not upload employee lists or real learning records until authentication, RLS, backup, privacy and operational checks are approved.
- The existing GitHub Pages prototype still stores learning progress in localStorage. Applying this migration alone does not switch the application to cloud persistence.
