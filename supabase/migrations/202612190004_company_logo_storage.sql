-- Company logo storage: public display, owner-only upload and removal.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('company-assets','company-assets',true,2097152,array['image/png','image/jpeg','image/webp','image/svg+xml'])
on conflict (id) do update set public=true,file_size_limit=2097152,allowed_mime_types=array['image/png','image/jpeg','image/webp','image/svg+xml'];

drop policy if exists "Public can view company logo" on storage.objects;
create policy "Public can view company logo" on storage.objects for select using (bucket_id='company-assets');

drop policy if exists "Owners can upload company logo" on storage.objects;
create policy "Owners can upload company logo" on storage.objects for insert to authenticated
with check (bucket_id='company-assets' and (storage.foldername(name))[1]='company'
 and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner'));

drop policy if exists "Owners can update company logo" on storage.objects;
create policy "Owners can update company logo" on storage.objects for update to authenticated
using (bucket_id='company-assets' and (storage.foldername(name))[1]='company'
 and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner'))
with check (bucket_id='company-assets' and (storage.foldername(name))[1]='company'
 and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner'));

drop policy if exists "Owners can remove company logo" on storage.objects;
create policy "Owners can remove company logo" on storage.objects for delete to authenticated
using (bucket_id='company-assets' and (storage.foldername(name))[1]='company'
 and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner'));
