-- Automated in-app alerts and outbound delivery queue.
begin;

create table if not exists public.notification_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  in_app_enabled boolean not null default true,
  email_enabled boolean not null default false,
  whatsapp_enabled boolean not null default false,
  email_address text,
  whatsapp_number text,
  updated_at timestamptz not null default now()
);
alter table public.notification_preferences enable row level security;
grant select, insert, update on public.notification_preferences to authenticated;
drop policy if exists "read own notification preferences" on public.notification_preferences;
create policy "read own notification preferences" on public.notification_preferences
 for select to authenticated using (user_id=(select auth.uid()));
drop policy if exists "manage own notification preferences" on public.notification_preferences;
create policy "manage own notification preferences" on public.notification_preferences
 for all to authenticated using (user_id=(select auth.uid())) with check (user_id=(select auth.uid()));

create table if not exists public.notification_delivery_queue (
 id uuid primary key default gen_random_uuid(),
 recipient_id uuid not null references auth.users(id) on delete cascade,
 channel text not null check(channel in ('email','whatsapp')),
 title text not null,
 message text not null,
 status text not null default 'needs_configuration' check(status in ('needs_configuration','queued','sent','failed')),
 provider_message_id text,
 error_message text,
 created_at timestamptz not null default now(),
 sent_at timestamptz
);
alter table public.notification_delivery_queue enable row level security;
revoke all on public.notification_delivery_queue from anon, authenticated;

create or replace function public.erp_emit_notification(p_title text,p_message text,p_category text,p_table text,p_record uuid,p_roles text[] default array['owner','accountant'])
returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u record; pref public.notification_preferences%rowtype;
begin
 for u in select id from public.profiles where role=any(p_roles) loop
   select * into pref from public.notification_preferences where user_id=u.id;
   if coalesce(pref.in_app_enabled,true) then
     insert into public.notifications(recipient_id,title,message,category,entity_table,entity_id)
     values(u.id,p_title,p_message,p_category,p_table,p_record);
   end if;
   if coalesce(pref.email_enabled,false) then
     insert into public.notification_delivery_queue(recipient_id,channel,title,message,status)
     values(u.id,'email',p_title,p_message,'needs_configuration');
   end if;
   if coalesce(pref.whatsapp_enabled,false) then
     insert into public.notification_delivery_queue(recipient_id,channel,title,message,status)
     values(u.id,'whatsapp',p_title,p_message,'needs_configuration');
   end if;
 end loop;
end $$;

create or replace function public.erp_notify_transaction() returns trigger
language plpgsql security definer set search_path=public,pg_temp as $$
declare label text;
begin
 label:=case when new.transaction_type='sale' then 'New sales entry' else 'New purchase entry' end;
 perform public.erp_emit_notification(label,coalesce(new.memo_no,'Transaction')||' · Total ৳'||new.total::text||' · Due ৳'||new.due::text,'transaction','transactions',new.id,array['owner','accountant']);
 if new.due>0 and new.transaction_type='sale' then
   perform public.erp_emit_notification('Customer due recorded','A sales balance of ৳'||new.due::text||' is outstanding.','sales_due','transactions',new.id,array['owner','accountant','sales']);
 end if;
 return new;
end $$;
drop trigger if exists erp_transaction_notifications on public.transactions;
create trigger erp_transaction_notifications after insert on public.transactions
for each row execute function public.erp_notify_transaction();

create or replace function public.erp_notify_attendance() returns trigger
language plpgsql security definer set search_path=public,pg_temp as $$
declare emp text;
begin
 select full_name into emp from public.employees where id=new.employee_id;
 perform public.erp_emit_notification('Attendance updated',coalesce(emp,'Employee')||' · '||new.attendance_date::text||' · '||new.status,'attendance','attendance',new.id,array['owner','accountant']);
 return new;
end $$;
drop trigger if exists erp_attendance_notifications on public.attendance;
create trigger erp_attendance_notifications after insert or update on public.attendance
for each row execute function public.erp_notify_attendance();

create or replace function public.erp_notify_rent_payment() returns trigger
language plpgsql security definer set search_path=public,pg_temp as $$
begin
 perform public.erp_emit_notification('Rent collection recorded','Collected ৳'||new.amount::text||' on '||new.payment_date::text||'. Accountant verification is pending.','rent_collection','rental_payments',new.id,array['owner','accountant']);
 return new;
end $$;
drop trigger if exists erp_rent_payment_notifications on public.rental_payments;
create trigger erp_rent_payment_notifications after insert on public.rental_payments
for each row execute function public.erp_notify_rent_payment();

create or replace function public.erp_notify_rental_approval() returns trigger
language plpgsql security definer set search_path=public,pg_temp as $$
begin
 if new.stage='accountant_verified' then
   perform public.erp_emit_notification('Rental collection verified','A rent collection is awaiting owner approval.','approval','rental_approval_events',new.id,array['owner']);
 elsif new.stage='owner_approved' then
   perform public.erp_emit_notification('Rental collection approved','The owner approved a rent collection.','approval','rental_approval_events',new.id,array['accountant','collector']);
 end if;
 return new;
end $$;
drop trigger if exists erp_rental_approval_notifications on public.rental_approval_events;
create trigger erp_rental_approval_notifications after insert on public.rental_approval_events
for each row execute function public.erp_notify_rental_approval();

-- Approval events are append-only, including for owners using the application.
create or replace function public.erp_block_approval_mutation() returns trigger
language plpgsql as $$ begin raise exception 'Approval history is immutable'; end $$;
drop trigger if exists rental_approval_no_update on public.rental_approval_events;
create trigger rental_approval_no_update before update or delete on public.rental_approval_events
for each row execute function public.erp_block_approval_mutation();

commit;
