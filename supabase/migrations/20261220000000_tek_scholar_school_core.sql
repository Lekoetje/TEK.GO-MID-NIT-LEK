-- TEK.SCHOLAR school-management schema.
-- Apply ONLY to the dedicated TEK.SCHOLAR Supabase project, never Midnight Store.
create extension if not exists pgcrypto;

-- Minimal account profile for the existing sign-in/profile UI.
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 user_id text not null unique,
 username text not null,
 email text not null,
 avatar_path text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
drop policy if exists "tek scholar profile owner access" on public.profiles;
create policy "tek scholar profile owner access" on public.profiles
 for all to authenticated using (id=auth.uid()) with check (id=auth.uid());
grant select,insert,update on public.profiles to authenticated;

insert into storage.buckets(id,name,public,file_size_limit)
values('school-private','school-private',false,52428800)
on conflict(id) do update set public=false,file_size_limit=52428800;
drop policy if exists "school private owner read" on storage.objects;
create policy "school private owner read" on storage.objects for select to authenticated
 using(bucket_id='school-private' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "school private owner upload" on storage.objects;
create policy "school private owner upload" on storage.objects for insert to authenticated
 with check(bucket_id='school-private' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "school private owner update" on storage.objects;
create policy "school private owner update" on storage.objects for update to authenticated
 using(bucket_id='school-private' and (storage.foldername(name))[1]=auth.uid()::text)
 with check(bucket_id='school-private' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "school private owner delete" on storage.objects;
create policy "school private owner delete" on storage.objects for delete to authenticated
 using(bucket_id='school-private' and (storage.foldername(name))[1]=auth.uid()::text);


create table if not exists public.schools (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  code text unique,
  currency char(3) not null default 'LSL',
  timezone text not null default 'Africa/Maseru',
  status text not null default 'active' check (status in ('active','suspended','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.school_members (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('super_admin','admin','principal','bursar','teacher','student')),
  status text not null default 'active' check (status in ('invited','active','suspended')),
  created_at timestamptz not null default now(),
  unique (school_id,user_id,role)
);

create table if not exists public.academic_years (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  name text not null,
  starts_on date not null,
  ends_on date not null,
  status text not null default 'planned' check (status in ('planned','active','closed')),
  created_at timestamptz not null default now(),
  check (ends_on > starts_on),
  unique (school_id,name)
);

create table if not exists public.terms (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  academic_year_id uuid not null references public.academic_years(id),
  name text not null,
  starts_on date not null,
  ends_on date not null,
  status text not null default 'planned' check (status in ('planned','active','closed')),
  unique (school_id,academic_year_id,name),
  check (ends_on > starts_on)
);

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  code text not null,
  name text not null,
  level text,
  stream text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (school_id,code)
);

create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  code text not null,
  name text not null,
  is_core boolean not null default true,
  active boolean not null default true,
  unique (school_id,code)
);

create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  admission_number text not null,
  first_name text not null,
  last_name text not null,
  date_of_birth date,
  gender text,
  student_user_id uuid references auth.users(id) on delete set null,
  status text not null default 'active' check (status in ('active','transferred','graduated','withdrawn')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (school_id,admission_number)
);

create table if not exists public.enrolments (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  student_id uuid not null references public.students(id),
  class_id uuid not null references public.classes(id),
  term_id uuid not null references public.terms(id),
  status text not null default 'active' check (status in ('active','ended')),
  created_at timestamptz not null default now(),
  unique (student_id,term_id)
);

create table if not exists public.teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  teacher_user_id uuid not null references auth.users(id) on delete cascade,
  class_id uuid not null references public.classes(id),
  subject_id uuid not null references public.subjects(id),
  term_id uuid not null references public.terms(id),
  is_class_teacher boolean not null default false,
  unique (teacher_user_id,class_id,subject_id,term_id)
);

create table if not exists public.assessment_components (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  term_id uuid not null references public.terms(id),
  code text not null,
  name text not null,
  max_score numeric(8,2) not null check (max_score > 0),
  weight numeric(6,3) not null check (weight >= 0 and weight <= 100),
  unique (subject_id,term_id,code)
);

create table if not exists public.grading_scales (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  name text not null,
  min_score numeric(6,2) not null,
  max_score numeric(6,2) not null,
  grade text not null,
  points numeric(6,2),
  remark text,
  check (max_score >= min_score),
  unique (school_id,name,min_score,max_score)
);

create table if not exists public.result_batches (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  class_id uuid not null references public.classes(id),
  subject_id uuid not null references public.subjects(id),
  term_id uuid not null references public.terms(id),
  created_by uuid not null references auth.users(id),
  status text not null default 'draft' check (status in ('draft','submitted','approved','rejected','published','locked')),
  submitted_at timestamptz,
  approved_by uuid references auth.users(id),
  approved_at timestamptz,
  locked_at timestamptz,
  reopened_reason text,
  created_at timestamptz not null default now()
);

create table if not exists public.results (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  batch_id uuid not null references public.result_batches(id),
  student_id uuid not null references public.students(id),
  component_id uuid not null references public.assessment_components(id),
  score numeric(8,2) not null check (score >= 0),
  teacher_remark text,
  created_by uuid not null references auth.users(id),
  updated_at timestamptz not null default now(),
  unique (student_id,component_id),
  check (score >= 0)
);

create table if not exists public.attendance_records (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  student_id uuid not null references public.students(id),
  class_id uuid not null references public.classes(id),
  term_id uuid not null references public.terms(id),
  attendance_date date not null,
  status text not null check (status in ('present','absent','late','excused')),
  note text,
  recorded_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique (student_id,attendance_date)
);

create table if not exists public.fee_items (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  code text not null,
  name text not null,
  active boolean not null default true,
  unique (school_id,code)
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  student_id uuid not null references public.students(id),
  term_id uuid not null references public.terms(id),
  invoice_number text not null,
  due_on date,
  status text not null default 'issued' check (status in ('draft','issued','void')),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique (school_id,invoice_number)
);

create table if not exists public.invoice_lines (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id),
  fee_item_id uuid not null references public.fee_items(id),
  description text not null,
  quantity numeric(10,2) not null default 1 check (quantity > 0),
  unit_amount numeric(12,2) not null check (unit_amount >= 0),
  discount_amount numeric(12,2) not null default 0 check (discount_amount >= 0),
  check (discount_amount <= quantity * unit_amount)
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  invoice_id uuid not null references public.invoices(id),
  amount numeric(12,2) not null check (amount > 0),
  currency char(3) not null default 'LSL',
  method text not null check (method in ('cash','bank','mobile_money','card','other')),
  transaction_reference text,
  paid_at timestamptz not null default now(),
  recorded_by uuid not null references auth.users(id),
  voided_at timestamptz,
  voided_by uuid references auth.users(id),
  void_reason text,
  created_at timestamptz not null default now(),
  check ((voided_at is null and void_reason is null) or (voided_at is not null and length(trim(void_reason)) > 0))
);

create table if not exists public.audit_logs (
  id bigint generated always as identity primary key,
  school_id uuid references public.schools(id) on delete set null,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity text not null,
  entity_id text,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.report_cards (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  student_id uuid not null references public.students(id),
  term_id uuid not null references public.terms(id),
  version integer not null default 1,
  storage_path text,
  published_at timestamptz,
  generated_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique (student_id,term_id,version)
);

create index if not exists enrolments_class_term_idx on public.enrolments(class_id,term_id);
create index if not exists assignments_teacher_term_idx on public.teacher_assignments(teacher_user_id,term_id);
create index if not exists results_batch_idx on public.results(batch_id);
create index if not exists attendance_class_date_idx on public.attendance_records(class_id,attendance_date);
create index if not exists invoices_student_term_idx on public.invoices(student_id,term_id);
create index if not exists payments_invoice_idx on public.payments(invoice_id);
create index if not exists audit_school_created_idx on public.audit_logs(school_id,created_at desc);

create or replace function public.is_school_member(p_school_id uuid)
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.school_members m where m.school_id=p_school_id and m.user_id=auth.uid() and m.status='active') $$;

create or replace function public.has_school_role(p_school_id uuid, p_roles text[])
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.school_members m where m.school_id=p_school_id and m.user_id=auth.uid() and m.status='active' and m.role=any(p_roles)) $$;

create or replace function public.is_assigned_teacher(p_school_id uuid,p_class_id uuid,p_term_id uuid,p_subject_id uuid default null)
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.teacher_assignments a where a.school_id=p_school_id and a.teacher_user_id=auth.uid() and a.class_id=p_class_id and a.term_id=p_term_id and (p_subject_id is null or a.subject_id=p_subject_id)) $$;

alter table public.schools enable row level security;
alter table public.school_members enable row level security;
alter table public.academic_years enable row level security;
alter table public.terms enable row level security;
alter table public.classes enable row level security;
alter table public.subjects enable row level security;
alter table public.students enable row level security;
alter table public.enrolments enable row level security;
alter table public.teacher_assignments enable row level security;
alter table public.assessment_components enable row level security;
alter table public.grading_scales enable row level security;
alter table public.result_batches enable row level security;
alter table public.results enable row level security;
alter table public.attendance_records enable row level security;
alter table public.fee_items enable row level security;
alter table public.invoices enable row level security;
alter table public.invoice_lines enable row level security;
alter table public.payments enable row level security;
alter table public.audit_logs enable row level security;
alter table public.report_cards enable row level security;

create policy "school members read school" on public.schools for select to authenticated using (public.is_school_member(id));
create policy "school admins update school" on public.schools for update to authenticated using (public.has_school_role(id,array['super_admin','admin'])) with check (public.has_school_role(id,array['super_admin','admin']));
create policy "members read memberships" on public.school_members for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage memberships" on public.school_members for all to authenticated
 using (public.has_school_role(school_id,array['super_admin','admin']))
 with check (
   public.has_school_role(school_id,array['super_admin','admin'])
   and (role <> 'super_admin' or public.has_school_role(school_id,array['super_admin']))
 );

create policy "members read academic years" on public.academic_years for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage academic years" on public.academic_years for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin'])) with check (public.has_school_role(school_id,array['super_admin','admin']));
create policy "members read terms" on public.terms for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage terms" on public.terms for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin'])) with check (public.has_school_role(school_id,array['super_admin','admin']));
create policy "members read classes" on public.classes for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage classes" on public.classes for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal'])) with check (public.has_school_role(school_id,array['super_admin','admin','principal']));
create policy "members read subjects" on public.subjects for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage subjects" on public.subjects for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal'])) with check (public.has_school_role(school_id,array['super_admin','admin','principal']));

create policy "staff read student records" on public.students for select to authenticated using (
 public.has_school_role(school_id,array['super_admin','admin','principal','bursar']) or
 exists(select 1 from public.enrolments e where e.student_id=students.id and public.is_assigned_teacher(e.school_id,e.class_id,e.term_id)) or
 student_user_id=auth.uid()
);
create policy "admins manage student records" on public.students for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin'])) with check (public.has_school_role(school_id,array['super_admin','admin']));
create policy "members read enrolments" on public.enrolments for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage enrolments" on public.enrolments for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin'])) with check (public.has_school_role(school_id,array['super_admin','admin']));
create policy "members read assignments" on public.teacher_assignments for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage assignments" on public.teacher_assignments for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal'])) with check (public.has_school_role(school_id,array['super_admin','admin','principal']));

create policy "members read assessment setup" on public.assessment_components for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage assessment setup" on public.assessment_components for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal'])) with check (public.has_school_role(school_id,array['super_admin','admin','principal']));
create policy "members read grading scales" on public.grading_scales for select to authenticated using (public.is_school_member(school_id));
create policy "admins manage grading scales" on public.grading_scales for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal'])) with check (public.has_school_role(school_id,array['super_admin','admin','principal']));

create policy "assigned teachers read batches" on public.result_batches for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal']) or public.is_assigned_teacher(school_id,class_id,term_id,subject_id));
create policy "teachers create draft batches" on public.result_batches for insert to authenticated with check (created_by=auth.uid() and status='draft' and public.is_assigned_teacher(school_id,class_id,term_id,subject_id));
create policy "teachers update own draft batches" on public.result_batches for update to authenticated using (created_by=auth.uid() and status='draft' and public.is_assigned_teacher(school_id,class_id,term_id,subject_id)) with check (created_by=auth.uid() and status in ('draft','submitted') and public.is_assigned_teacher(school_id,class_id,term_id,subject_id));
create policy "admins approve batches" on public.result_batches for update to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal'])) with check (public.has_school_role(school_id,array['super_admin','admin','principal']));
create policy "assigned teachers read results" on public.results for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal']) or exists(select 1 from public.result_batches b where b.id=batch_id and public.is_assigned_teacher(b.school_id,b.class_id,b.term_id,b.subject_id)) or exists(select 1 from public.students s where s.id=student_id and s.student_user_id=auth.uid()));
create policy "teachers enter draft results" on public.results for insert to authenticated with check (created_by=auth.uid() and exists(select 1 from public.result_batches b where b.id=batch_id and b.status='draft' and public.is_assigned_teacher(b.school_id,b.class_id,b.term_id,b.subject_id)));
create policy "teachers edit draft results" on public.results for update to authenticated using (exists(select 1 from public.result_batches b where b.id=batch_id and b.status='draft' and public.is_assigned_teacher(b.school_id,b.class_id,b.term_id,b.subject_id))) with check (exists(select 1 from public.result_batches b where b.id=batch_id and b.status='draft' and public.is_assigned_teacher(b.school_id,b.class_id,b.term_id,b.subject_id)));

create policy "assigned teachers read attendance" on public.attendance_records for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal']) or public.is_assigned_teacher(school_id,class_id,term_id));
create policy "assigned teachers record attendance" on public.attendance_records for insert to authenticated with check (recorded_by=auth.uid() and public.is_assigned_teacher(school_id,class_id,term_id));
create policy "admins manage attendance" on public.attendance_records for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin'])) with check (public.has_school_role(school_id,array['super_admin','admin']));

-- Finance tables are never granted to teachers. Teachers receive a status-only RPC.
create policy "finance roles read fee items" on public.fee_items for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal','bursar']));
create policy "finance admins manage fee items" on public.fee_items for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','bursar'])) with check (public.has_school_role(school_id,array['super_admin','admin','bursar']));
create policy "finance roles read invoices" on public.invoices for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal','bursar']));
create policy "finance admins manage invoices" on public.invoices for all to authenticated using (public.has_school_role(school_id,array['super_admin','admin','bursar'])) with check (public.has_school_role(school_id,array['super_admin','admin','bursar']));
create policy "finance roles read invoice lines" on public.invoice_lines for select to authenticated using (exists(select 1 from public.invoices i where i.id=invoice_id and public.has_school_role(i.school_id,array['super_admin','admin','principal','bursar'])));
create policy "finance admins manage invoice lines" on public.invoice_lines for all to authenticated using (exists(select 1 from public.invoices i where i.id=invoice_id and public.has_school_role(i.school_id,array['super_admin','admin','bursar']))) with check (exists(select 1 from public.invoices i where i.id=invoice_id and public.has_school_role(i.school_id,array['super_admin','admin','bursar'])));
create policy "finance roles read payments" on public.payments for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal','bursar']));
create policy "bursar records payments" on public.payments for insert to authenticated with check (recorded_by=auth.uid() and public.has_school_role(school_id,array['super_admin','admin','bursar']));
-- Payment corrections are append-only: void through the audited RPC, never edit/delete ledger rows.
revoke update,delete on public.payments from authenticated;
create or replace function public.void_school_payment(p_payment_id uuid,p_reason text)
returns void language plpgsql security definer set search_path=public
as $
declare v_school_id uuid;
begin
 if length(trim(coalesce(p_reason,''))) < 5 then raise exception 'A clear void reason is required'; end if;
 select school_id into v_school_id from public.payments where id=p_payment_id and voided_at is null;
 if v_school_id is null then raise exception 'Payment not found or already voided'; end if;
 if not public.has_school_role(v_school_id,array['super_admin','admin','bursar']) then raise exception 'Not authorised to void this payment'; end if;
 update public.payments set voided_at=now(),voided_by=auth.uid(),void_reason=trim(p_reason) where id=p_payment_id;
 insert into public.audit_logs(school_id,actor_id,action,entity,entity_id,after_data)
 values(v_school_id,auth.uid(),'void','payment',p_payment_id::text,jsonb_build_object('reason',trim(p_reason)));
end $;
revoke all on function public.void_school_payment(uuid,text) from public;
grant execute on function public.void_school_payment(uuid,text) to authenticated;

create or replace function public.teacher_fee_status(p_student_ids uuid[],p_term_id uuid)
returns table(student_id uuid,fee_status text)
language plpgsql stable security definer set search_path=public
as $$
begin
 if exists (
   select 1 from unnest(p_student_ids) requested(student_id)
   where not exists (
     select 1 from public.enrolments e
     join public.teacher_assignments a on a.school_id=e.school_id and a.class_id=e.class_id and a.term_id=e.term_id
     where e.student_id=requested.student_id and e.term_id=p_term_id and a.teacher_user_id=auth.uid()
   )
 ) then raise exception 'Not authorised for one or more students'; end if;
 return query
 with student_invoices as (
   select i.student_id,i.id,
     coalesce(sum(l.quantity*l.unit_amount-l.discount_amount),0) as total_due,
     coalesce((select sum(p.amount) from public.payments p where p.invoice_id=i.id and p.voided_at is null),0) as total_paid
   from public.invoices i left join public.invoice_lines l on l.invoice_id=i.id
   where i.student_id=any(p_student_ids) and i.term_id=p_term_id and i.status='issued'
   group by i.student_id,i.id
 ), totals as (
   select s.id as student_id,count(si.id) as invoice_count,
     coalesce(sum(si.total_due),0) as due,coalesce(sum(si.total_paid),0) as paid
   from public.students s left join student_invoices si on si.student_id=s.id
   where s.id=any(p_student_ids)
     and exists(select 1 from public.enrolments e join public.teacher_assignments a
       on a.school_id=e.school_id and a.class_id=e.class_id and a.term_id=e.term_id
       where e.student_id=s.id and e.term_id=p_term_id and a.teacher_user_id=auth.uid())
   group by s.id
 )
 select t.student_id,
   case when t.invoice_count=0 then 'No invoice'
        when t.paid<=0 then 'Unpaid'
        when t.paid>=t.due then 'Paid'
        else 'Partial' end
 from totals t;
end $$;
revoke all on function public.teacher_fee_status(uuid[],uuid) from public;
grant execute on function public.teacher_fee_status(uuid[],uuid) to authenticated;

create policy "members read report cards" on public.report_cards for select to authenticated using (
 public.has_school_role(school_id,array['super_admin','admin','principal']) or
 exists(select 1 from public.students s where s.id=student_id and s.student_user_id=auth.uid())
);
create policy "admins create report cards" on public.report_cards for insert to authenticated with check (public.has_school_role(school_id,array['super_admin','admin','principal']));
create policy "members read audit logs" on public.audit_logs for select to authenticated using (public.has_school_role(school_id,array['super_admin','admin','principal','bursar']));
create policy "system append audit logs" on public.audit_logs for insert to authenticated with check (actor_id=auth.uid() and public.is_school_member(school_id));

grant usage on schema public to authenticated;
grant select on public.schools,public.school_members,public.academic_years,public.terms,public.classes,public.subjects,public.students,public.enrolments,public.teacher_assignments,public.assessment_components,public.grading_scales,public.result_batches,public.results,public.attendance_records,public.report_cards,public.audit_logs to authenticated;
grant insert,update on public.schools,public.school_members,public.academic_years,public.terms,public.classes,public.subjects,public.students,public.enrolments,public.teacher_assignments,public.assessment_components,public.grading_scales,public.result_batches,public.results,public.attendance_records,public.report_cards to authenticated;
grant select,insert,update on public.fee_items,public.invoices,public.invoice_lines,public.payments to authenticated;
revoke all on public.payments,public.invoices,public.invoice_lines,public.fee_items from anon;


-- Capture critical changes in an append-only audit trail.
create or replace function public.capture_school_audit()
returns trigger language plpgsql security definer set search_path=public
as $$
declare
 v_school_id uuid;
 v_entity_id text;
 v_before jsonb;
 v_after jsonb;
begin
 if tg_op='DELETE' then
   v_school_id:=old.school_id; v_entity_id:=old.id::text; v_before:=to_jsonb(old);
 elsif tg_op='UPDATE' then
   v_school_id:=new.school_id; v_entity_id:=new.id::text; v_before:=to_jsonb(old); v_after:=to_jsonb(new);
 else
   v_school_id:=new.school_id; v_entity_id:=new.id::text; v_after:=to_jsonb(new);
 end if;
 insert into public.audit_logs(school_id,actor_id,action,entity,entity_id,before_data,after_data)
 values(v_school_id,auth.uid(),lower(tg_op),tg_table_name,v_entity_id,v_before,v_after);
 if tg_op='DELETE' then return old; else return new; end if;
end $$;

drop trigger if exists audit_school_students on public.students;
create trigger audit_school_students after insert or update or delete on public.students
for each row execute function public.capture_school_audit();
drop trigger if exists audit_school_results on public.results;
create trigger audit_school_results after insert or update or delete on public.results
for each row execute function public.capture_school_audit();
drop trigger if exists audit_school_invoices on public.invoices;
create trigger audit_school_invoices after insert or update or delete on public.invoices
for each row execute function public.capture_school_audit();
drop trigger if exists audit_school_payments on public.payments;
create trigger audit_school_payments after insert or update or delete on public.payments
for each row execute function public.capture_school_audit();
drop trigger if exists audit_school_attendance on public.attendance_records;
create trigger audit_school_attendance after insert or update or delete on public.attendance_records
for each row execute function public.capture_school_audit();

-- Audit rows are append-only for authenticated users.
revoke update,delete on public.audit_logs from authenticated;
