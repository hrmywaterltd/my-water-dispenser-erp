-- Role-gated approval actions for authenticated staff.
begin;
grant select, insert on public.rental_approval_events to authenticated;
drop policy if exists "read rental approval history" on public.rental_approval_events;
create policy "read rental approval history" on public.rental_approval_events
 for select to authenticated using (exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('owner','accountant')));
drop policy if exists "accountant verify rental collections" on public.rental_approval_events;
create policy "accountant verify rental collections" on public.rental_approval_events
 for insert to authenticated
 with check (
   actor_id=(select auth.uid()) and actor_role='accountant' and stage='accountant_verified'
   and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='accountant')
 );
drop policy if exists "owner approve rental collections" on public.rental_approval_events;
create policy "owner approve rental collections" on public.rental_approval_events
 for insert to authenticated
 with check (
   actor_id=(select auth.uid()) and actor_role='owner' and stage='owner_approved'
   and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='owner')
 );
drop policy if exists "collector record rental collection" on public.rental_approval_events;
create policy "collector record rental collection" on public.rental_approval_events
 for insert to authenticated
 with check (
   actor_id=(select auth.uid()) and actor_role in ('staff','sales','owner') and stage='collected'
   and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role in ('collector','staff','sales','owner'))
 );
commit;
