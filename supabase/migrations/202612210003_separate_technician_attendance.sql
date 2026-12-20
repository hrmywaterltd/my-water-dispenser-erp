begin;
alter table public.technician_attendance_credentials
  add column if not exists portal_key_hash text unique;
create table if not exists public.technician_attendance_requests (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees(id) on delete cascade,
  employee_name text not null,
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
create index if not exists technician_attendance_requests_status_idx
 on public.technician_attendance_requests(status, submitted_at desc);
create index if not exists technician_attendance_requests_employee_idx
 on public.technician_attendance_requests(employee_id, attendance_date desc);
alter table public.technician_attendance_requests enable row level security;
revoke all on public.technician_attendance_requests from anon, authenticated;
grant all on public.technician_attendance_requests to service_role;
commit;