# KPT Learning Hub — MVP

Prototype of an internal learning hub for KPT Group.

## Current prototype
- Course catalogue with the KPT onboarding course (8 modules)
- Lesson completion tracking and quiz attempts
- HR demo authoring: create draft courses, add lessons/questions, review the course list, publish/unpublish
- Local learning report: started courses, completed courses, quiz attempts, average score, demo pass rate, course breakdown
- CSV export of quiz attempts

## Run locally
Open `index.html` in a modern browser. The prototype stores demo data in that browser's `localStorage`.

## Supabase preparation
- `DATA_MODEL.sql`: initial relational model
- `supabase/migrations/001_initial_schema_and_rls.sql`: expanded schema and row-level security baseline for review/testing
- `supabase/migrations/002_learning_sync_and_secure_quiz.sql`: stable external keys for course/lesson/quiz sync and server-side quiz grading RPC.
- Quiz answer keys are separated from learner-readable quiz prompts. Grading is intended to run server-side (for example, in a Supabase Edge Function).

The migration is a draft starting point, not a certified security review. Test every policy with separate learner, manager, content editor and HR admin accounts before any real data is loaded. In particular, validate profile provisioning, manager scope, assignment workflows, and server-side quiz grading.

## Important limitations
This is still a front-end prototype, not a production LMS. It does not yet provide real user accounts, shared database connection, multi-user synchronization, server-side quiz grading, secure file storage, or production hosting. The role switch is a demo control and is not access security. The prototype's browser-side quiz scoring is not secure for official assessment.

Use synthetic/demo data only. Do not enter employee personal data or confidential company information until authentication, database access controls, privacy review, backups, and deployment security have been implemented and approved.

## Recommended next steps
1. Create a Supabase project and configure authentication and profile provisioning.
2. Review and test the SQL migration/RLS policies in a staging project.
3. Apply migration 002 in staging; seed stable course/lesson/quiz keys and validate RLS.
4. Connect learner progress and assignments to the shared database; quiz attempts must use the secure grading RPC.
5. Replace demo role switching with authenticated roles and verify access with separate test accounts.
5. Add pre/post assessments, competency-level analysis and manager-validated application reviews.
6. Pilot with a small group using approved content before wider rollout.

## Content governance
HR policy content in the onboarding source package must be checked against current approved KPT policies and applicable law before publication to employees. Course publication in this prototype is only a local demo state.
