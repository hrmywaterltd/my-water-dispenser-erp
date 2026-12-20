begin;
create table if not exists public.technician_attendance_credentials (
  employee_id uuid primary key references public.employees(id) on delete cascade,
  pin_hash text not null,
  pin_salt text not null,
  failed_attempts integer not null default 0 check (failed_attempts >= 0),
  locked_until timestamptz,
  session_hash text,
  session_expires_at timestamptz,
  updated_at timestamptz not null default now()
);
alter table public.technician_attendance_credentials enable row level security;
revoke all on public.technician_attendance_credentials from anon, authenticated;
grant all on public.technician_attendance_credentials to service_role;
alter table public.attendance_requests alter column submitted_by drop not null;
create index if not exists attendance_requests_employee_submitted_idx
  on public.attendance_requests(employee_id, submitted_at desc);
commit;
