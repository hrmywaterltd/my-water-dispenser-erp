create or replace function public.get_employee_qr_profile(p_employee_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to ''
as $function$
with cfg as (
  select visible_fields from public.employee_qr_settings where id=true
), emp as (
  select e.* from public.employees e
  where e.id=p_employee_id and e.deleted_at is null
  limit 1
)
select jsonb_strip_nulls(jsonb_build_object(
 'photo_url',case when coalesce((select (visible_fields->>'photo')::boolean from cfg),true) and nullif(e.photo_path,'') is not null then 'https://ftytphhrzzfkppfzdeoo.supabase.co/storage/v1/object/public/employee-photos/'||e.photo_path end,
 'photo_path',case when coalesce((select (visible_fields->>'photo')::boolean from cfg),true) then nullif(e.photo_path,'') end,
 'employee_code',case when coalesce((select (visible_fields->>'employee_code')::boolean from cfg),true) then e.employee_code end,
 'full_name',case when coalesce((select (visible_fields->>'full_name')::boolean from cfg),true) then e.full_name end,
 'job_title',case when coalesce((select (visible_fields->>'job_title')::boolean from cfg),true) then e.job_title end,
 'department',case when coalesce((select (visible_fields->>'department')::boolean from cfg),true) then e.department end,
 'employment_status',case when coalesce((select (visible_fields->>'employment_status')::boolean from cfg),true) then e.employment_status end,
 'join_date',case when coalesce((select (visible_fields->>'join_date')::boolean from cfg),true) then e.join_date end,
 'left_date',case when coalesce((select (visible_fields->>'left_date')::boolean from cfg),true) then e.left_date end,
 'inactive_date',case when coalesce((select (visible_fields->>'inactive_date')::boolean from cfg),true) then e.inactive_date end,
 'contact_number',case when coalesce((select (visible_fields->>'contact_number')::boolean from cfg),true) then e.emergency_contact_number end,
 'official_contact_number',case when coalesce((select (visible_fields->>'official_contact_number')::boolean from cfg),true) then e.emergency_official_number end,
 'email',case when coalesce((select (visible_fields->>'email')::boolean from cfg),true) then e.email end,
 'blood_group',case when coalesce((select (visible_fields->>'blood_group')::boolean from cfg),true) then e.blood_group end,
 'address',case when coalesce((select (visible_fields->>'address')::boolean from cfg),false) then e.address end,
 'nid',case when coalesce((select (visible_fields->>'nid')::boolean from cfg),false) then e.nid end,
 'salary',case when coalesce((select (visible_fields->>'salary')::boolean from cfg),false) then e.salary end,
 'attendance',case when coalesce((select (visible_fields->>'attendance')::boolean from cfg),true) then coalesce((
   select jsonb_agg(jsonb_build_object('id',x.id,'attendance_date',x.attendance_date,'status',x.status,'check_in',x.check_in,'check_out',x.check_out,'notes',x.notes) order by x.attendance_date desc)
   from (select a.id,a.attendance_date,a.status,a.check_in,a.check_out,a.notes from public.attendance a where a.employee_id=e.id and a.deleted_at is null order by a.attendance_date desc limit 365)x
 ),'[]'::jsonb) end
))
from emp e;
$function$;
