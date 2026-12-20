alter table public.technician_attendance_credentials
  add column if not exists portal_key text;

alter table public.technician_attendance_requests
  drop constraint if exists technician_attendance_requests_employee_id_attendance_date_key;

create index if not exists technician_attendance_requests_month_idx
  on public.technician_attendance_requests (attendance_date desc, submitted_at desc);

notify pgrst, 'reload schema';
