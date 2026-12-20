begin;
grant select, update on public.technician_attendance_requests to authenticated;
drop policy if exists technician_attendance_admin_read on public.technician_attendance_requests;
create policy technician_attendance_admin_read on public.technician_attendance_requests
 for select to authenticated
 using (exists (select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','admin')));
drop policy if exists technician_attendance_admin_review on public.technician_attendance_requests;
create policy technician_attendance_admin_review on public.technician_attendance_requests
 for update to authenticated
 using (exists (select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','admin')))
 with check (exists (select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','admin')));
commit;