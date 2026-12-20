begin;

create table if not exists public.attendance_requests (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees(id),
  employee_name text not null,
  submitted_by uuid not null references auth.users(id) on delete cascade,
  attendance_date date not null,
  check_in time not null,
  note text,
  latitude double precision,
  longitude double precision,
  location_accuracy_m double precision,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  rejection_note text,
  submitted_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique(employee_id, attendance_date),
  check (latitude is null or latitude between -90 and 90),
  check (longitude is null or longitude between -180 and 180),
  check (location_accuracy_m is null or location_accuracy_m >= 0)
);
create index if not exists attendance_requests_status_submitted_idx on public.attendance_requests(status, submitted_at desc);
create index if not exists attendance_requests_submitter_idx on public.attendance_requests(submitted_by, submitted_at desc);
alter table public.attendance_requests enable row level security;
grant select, insert, update on public.attendance_requests to authenticated;

drop policy if exists technicians_read_own_employee on public.employees;
create policy technicians_read_own_employee on public.employees for select to authenticated
using (employment_status='active' and deleted_at is null and exists (
 select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='technician'
 and lower(trim(p.full_name))=lower(trim(employees.full_name))
));

drop policy if exists admins_read_employees on public.employees;
create policy admins_read_employees on public.employees for select to authenticated
using (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin'));

drop policy if exists admins_read_attendance on public.attendance;
create policy admins_read_attendance on public.attendance for select to authenticated
using (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin'));
drop policy if exists admins_insert_attendance on public.attendance;
create policy admins_insert_attendance on public.attendance for insert to authenticated
with check (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin'));
drop policy if exists admins_update_attendance on public.attendance;
create policy admins_update_attendance on public.attendance for update to authenticated
using (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin'))
with check (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin'));

drop policy if exists attendance_requests_read_own_or_admin on public.attendance_requests;
create policy attendance_requests_read_own_or_admin on public.attendance_requests for select to authenticated
using (submitted_by=(select auth.uid()) or exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','admin')));

drop policy if exists technicians_submit_own_attendance_request on public.attendance_requests;
create policy technicians_submit_own_attendance_request on public.attendance_requests for insert to authenticated
with check (
 submitted_by=(select auth.uid()) and status='pending' and reviewed_by is null and reviewed_at is null
 and exists(select 1 from public.employees e join public.profiles p on p.id=(select auth.uid())
  where e.id=employee_id and e.employment_status='active' and e.deleted_at is null
  and p.role='technician' and lower(trim(p.full_name))=lower(trim(e.full_name)))
);

drop policy if exists admins_review_attendance_requests on public.attendance_requests;
create policy admins_review_attendance_requests on public.attendance_requests for update to authenticated
using (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','admin')))
with check (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','admin')));

commit;
