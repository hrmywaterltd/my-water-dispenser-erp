alter table public.technician_attendance_requests
  add column if not exists submitted_by uuid null;

notify pgrst, 'reload schema';
