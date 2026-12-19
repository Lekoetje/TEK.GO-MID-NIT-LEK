# TEK.SCHOLAR implementation notes

## Product source
The master product specification is `School_Management_System_100K_Master_Business_Plan.pdf`. Its technical core is a school operations platform: student records, school structure, teacher assignments, assessments/results, attendance, finance, privacy-safe teacher fee badges, report cards, audit and reporting.

## Agreed project constraints
- Build on the existing `tek-scholar-frontend` branch of `Lekoetje/TEK.GO-MID-NIT-LEK`.
- Keep the administrator workspace separate from staff/student workspaces.
- Initial release excludes parent/guardian accounts and parent portal workflows.
- Preserve the current production `main` branch and Midnight Store data.
- Do not apply this schema to the Midnight Store Supabase project.

## Architecture adaptation
The PDF recommends a modular monolith with PostgreSQL, role-based access, a finance boundary, audit logging and asynchronous reporting. The existing project is a static HTML/JavaScript frontend with Supabase/PostgreSQL. The first implementation increment keeps the current hosting shape and uses a dedicated TEK.SCHOLAR Supabase project for the PostgreSQL system of record. A later backend service can be introduced if queueing, imports or PDF workloads exceed the current deployment model.

## Role model for initial release
- Super Admin: product/platform ownership and school provisioning.
- Admin: school setup, student/staff records, assignments, approvals and access management.
- Principal: school-wide academic oversight and approvals.
- Bursar: invoices, payment ledger, receipts and reconciliation.
- Teacher: assigned classes/subjects, attendance and marks; fee status only.
- Student: own results and published report cards.
- Parent/Guardian: explicitly deferred from initial release.

## Finance privacy invariant
Teachers must never query or receive invoice, invoice-line, payment, amount, receipt, transaction-reference or payment-date data. The migration exposes only the `teacher_fee_status(student_ids, term_id)` RPC returning student IDs and Paid / Partial / Unpaid / No invoice status. Do not add finance table grants or policies for teachers.

## Important connection warning
The existing `supabase-config.js` on the frontend branch points to the Midnight Store Supabase project and the old frontend checks the `store_admins` table. It is not a TEK.SCHOLAR backend. Do not deploy the migration there. Provision a separate Supabase project, set its publishable URL/key, replace the old owner lookup with school membership checks, and then run the school migration.

## Implementation order
1. Provision isolated Supabase project and bootstrap the first Super Admin/Admin.
2. Connect auth/profile and school membership; keep admin routes server-authorised.
3. Implement student/staff, school structure and assignments.
4. Implement assessment components, marks grid, CSV preview and result batch lifecycle.
5. Implement attendance.
6. Implement bursar ledger, invoices, payments, voids and reconciliation.
7. Implement teacher fee-status projection and automated leak tests.
8. Implement report-card generation and immutable published versions.
9. Add student view, accessibility, performance, backups, UAT and pilot controls.

## Acceptance gates
- No parent account or portal in v1.
- Teacher cannot access another class or unassigned subject by changing an ID.
- Teacher cannot access finance data through UI, API, search, exports or errors.
- Published/locked result batches cannot be silently edited.
- Payments are auditable; corrections preserve history.
- All user-facing school data is scoped to school membership.
- Core module tests and role/IDOR tests pass before production.


## First-school bootstrap (one-time, Supabase SQL Editor)
After creating the dedicated TEK.SCHOLAR Supabase project and the first user through Supabase Auth, run this with the first user's Auth UUID. This administrative bootstrap is intentionally performed with the SQL Editor's privileged connection; ordinary users cannot create their own school-admin membership.

```sql
insert into public.schools (name,code,currency)
values ('YOUR SCHOOL NAME','SCHOOL-CODE','LSL')
returning id;

-- Use the returned school UUID and the first Auth user UUID:
insert into public.school_members (school_id,user_id,role,status)
values ('SCHOOL_UUID','AUTH_USER_UUID','super_admin','active'),
       ('SCHOOL_UUID','AUTH_USER_UUID','admin','active');
```

Then create the school's academic year, terms, classes, subjects and teacher assignments from the administrator workspace. Replace the sample school name/code before running the bootstrap. Do not paste database passwords or service-role keys into the browser application.
