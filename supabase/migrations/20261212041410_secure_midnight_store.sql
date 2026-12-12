-- Midnight Store initial schema.
-- All customer/workspace records are isolated to the authenticated owner.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  user_id text not null unique,
  username text not null,
  email text not null,
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.workspace_projects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  category text not null default 'Website Pages',
  description text,
  html_path text,
  preview_path text,
  status text not null default 'draft' check (status in ('draft','preview','locked','unlocked','archived')),
  price numeric(12,2),
  currency text not null default 'LSL',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.business_registrations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  registration_type text not null check (registration_type in ('sole','company')),
  business_name text,
  business_activity text,
  notes text,
  documents jsonb not null default '[]'::jsonb,
  status text not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.client_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  email text,
  phone text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.calendar_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  starts_at timestamptz not null,
  ends_at timestamptz,
  reminder_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.payment_orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  project_id uuid references public.workspace_projects(id) on delete set null,
  amount numeric(12,2) not null check (amount >= 0),
  currency text not null default 'LSL',
  status text not null default 'pending' check (status in ('pending','paid','failed','refunded','cancelled')),
  provider_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.workspace_activity (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists workspace_projects_owner_idx on public.workspace_projects(user_id, created_at desc);
create index if not exists business_registrations_owner_idx on public.business_registrations(user_id, created_at desc);
create index if not exists client_records_owner_idx on public.client_records(user_id, created_at desc);
create index if not exists calendar_events_owner_idx on public.calendar_events(user_id, starts_at);
create index if not exists payment_orders_owner_idx on public.payment_orders(user_id, created_at desc);
create index if not exists workspace_activity_owner_idx on public.workspace_activity(user_id, created_at desc);

alter table public.profiles enable row level security;
alter table public.workspace_projects enable row level security;
alter table public.business_registrations enable row level security;
alter table public.client_records enable row level security;
alter table public.calendar_events enable row level security;
alter table public.payment_orders enable row level security;
alter table public.workspace_activity enable row level security;

drop policy if exists "profile owner access" on public.profiles;
create policy "profile owner access" on public.profiles
  for all to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "workspace projects owner access" on public.workspace_projects;
create policy "workspace projects owner access" on public.workspace_projects
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "business registrations owner access" on public.business_registrations;
create policy "business registrations owner access" on public.business_registrations
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "client records owner access" on public.client_records;
create policy "client records owner access" on public.client_records
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "calendar events owner access" on public.calendar_events;
create policy "calendar events owner access" on public.calendar_events
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "payment orders owner read" on public.payment_orders;
create policy "payment orders owner read" on public.payment_orders
  for select to authenticated using (user_id = auth.uid());
drop policy if exists "payment orders owner create" on public.payment_orders;
create policy "payment orders owner create" on public.payment_orders
  for insert to authenticated with check (user_id = auth.uid() and status = 'pending');

drop policy if exists "workspace activity owner read" on public.workspace_activity;
create policy "workspace activity owner read" on public.workspace_activity
  for select to authenticated using (user_id = auth.uid());
drop policy if exists "workspace activity owner create" on public.workspace_activity;
create policy "workspace activity owner create" on public.workspace_activity
  for insert to authenticated with check (user_id = auth.uid());

grant usage on schema public to authenticated;
revoke all on all tables in schema public from anon;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.workspace_projects, public.business_registrations, public.client_records, public.calendar_events to authenticated;
grant select, insert on public.payment_orders, public.workspace_activity to authenticated;

insert into storage.buckets (id, name, public, file_size_limit)
values ('midnight-private', 'midnight-private', false, 52428800)
on conflict (id) do update set public = false, file_size_limit = 52428800;

drop policy if exists "midnight private owner read" on storage.objects;
create policy "midnight private owner read" on storage.objects
  for select to authenticated using (
    bucket_id = 'midnight-private' and (storage.foldername(name))[1] = auth.uid()::text
  );
drop policy if exists "midnight private owner upload" on storage.objects;
create policy "midnight private owner upload" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'midnight-private' and (storage.foldername(name))[1] = auth.uid()::text
  );
drop policy if exists "midnight private owner update" on storage.objects;
create policy "midnight private owner update" on storage.objects
  for update to authenticated using (
    bucket_id = 'midnight-private' and (storage.foldername(name))[1] = auth.uid()::text
  ) with check (
    bucket_id = 'midnight-private' and (storage.foldername(name))[1] = auth.uid()::text
  );
drop policy if exists "midnight private owner delete" on storage.objects;
create policy "midnight private owner delete" on storage.objects
  for delete to authenticated using (
    bucket_id = 'midnight-private' and (storage.foldername(name))[1] = auth.uid()::text
  );
