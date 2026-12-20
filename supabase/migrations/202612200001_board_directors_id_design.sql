-- Expose only the non-sensitive Board of Directors ID typography preferences
-- through the existing QR profile RPC. The employee_qr_settings table remains owner-only.
create or replace function public.get_management_qr_profile(p_management_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to ''
as $function$
with cfg as (
  select management_visible_fields
  from public.employee_qr_settings
  where id = true
),
m as (
  select *
  from public.management_members
  where id = p_management_id
)
select case
  when m.id is null then null
  else jsonb_strip_nulls(jsonb_build_object(
    'member_type', 'management',
    'photo_url', case
      when coalesce((select (management_visible_fields->>'photo')::boolean from cfg), true)
        and nullif(m.photo_path, '') is not null
      then 'https://ftytphhrzzfkppfzdeoo.supabase.co/storage/v1/object/public/employee-photos/' || m.photo_path
    end,
    'management_code', case when coalesce((select (management_visible_fields->>'management_code')::boolean from cfg), true) then m.management_code end,
    'full_name', case when coalesce((select (management_visible_fields->>'full_name')::boolean from cfg), true) then m.full_name end,
    'job_title', case when coalesce((select (management_visible_fields->>'job_title')::boolean from cfg), true) then m.job_title end,
    'department', case when coalesce((select (management_visible_fields->>'department')::boolean from cfg), true) then m.department end,
    'join_date', case when coalesce((select (management_visible_fields->>'join_date')::boolean from cfg), true) then m.join_date end,
    'contact_number', case when coalesce((select (management_visible_fields->>'contact_number')::boolean from cfg), true) then m.emergency_contact_number end,
    'official_contact_number', case when coalesce((select (management_visible_fields->>'official_contact_number')::boolean from cfg), true) then m.emergency_official_number end,
    'email', case when coalesce((select (management_visible_fields->>'email')::boolean from cfg), true) then m.email end,
    'blood_group', case when coalesce((select (management_visible_fields->>'blood_group')::boolean from cfg), true) then m.blood_group end,
    'address', case when coalesce((select (management_visible_fields->>'address')::boolean from cfg), false) then m.address end,
    'nid', case when coalesce((select (management_visible_fields->>'nid')::boolean from cfg), false) then m.nid end,
    'id_design', jsonb_build_object(
      'font_family', coalesce((select management_visible_fields->>'__font_family' from cfg), 'Inter'),
      'font_color', coalesce((select management_visible_fields->>'__font_color' from cfg), '#183b56')
    )
  ))
end
from m;
$function$;
