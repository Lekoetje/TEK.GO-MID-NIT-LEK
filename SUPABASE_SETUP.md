# TEK.SCHOLAR — Supabase setup

TEK.SCHOLAR must use its own Supabase project. **Do not reuse the Midnight Store Supabase project.**

## 1. Create the dedicated project
1. Create a new Supabase project for TEK.SCHOLAR.
2. Keep its database password private.
3. In Project Settings → API Keys, copy the Project URL and Publishable key.
4. Set those two public values in `supabase-config.js` as `url` and `publishableKey`. Never use a service-role/secret key in browser code.

## 2. Apply the school schema
Run the SQL migration in `supabase/migrations/20261220000000_tek_scholar_school_core.sql` against the dedicated project only. Review the migration and verify it in a non-production project before using real student records.

## 3. Bootstrap the first administrator
1. Create the first Auth user from Supabase Authentication.
2. In the SQL Editor, create the school and attach the first user as `super_admin` and `admin`, following the bootstrap example in `docs/TEK_SCHOLAR_IMPLEMENTATION.md`.
3. Create the academic year, terms, classes and subjects.
4. Add staff Auth users and assign their school roles. Add teacher assignments before teachers enter marks or attendance.

## 4. Access rules
- Users without an active `school_members` record cannot enter the school workspace.
- The administrator workspace is hidden from ordinary users and protected by database role checks.
- Teachers are restricted to assigned classes and subjects.
- Teacher fee status is returned only by `teacher_fee_status`; teachers must not receive invoice, payment, amount, receipt or transaction-reference fields.
- Parent/guardian accounts are excluded from the initial release.

## 5. Verification before launch
- Test every role using separate test accounts.
- Attempt cross-class and cross-subject ID changes.
- Confirm teachers cannot query finance tables directly or infer payment details from search, exports or errors.
- Verify result submission, approval and locking.
- Verify payment voids preserve the ledger and record a reason.
- Complete backup/restore and security review before importing real student data.

The repository's previous Supabase configuration belonged to Midnight Store. It has been disconnected from this TEK.SCHOLAR branch to prevent school records being written to the wrong database. Sign-in will remain unavailable until the dedicated project values are supplied and configured.
