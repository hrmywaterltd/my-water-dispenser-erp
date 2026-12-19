-- Additive ERP workflow migration. Apply only after reviewing on a staging Supabase branch.
begin;

alter table public.rental_contracts
  add column if not exists form_no text,
  add column if not exists page_no integer,
  add column if not exists phone_2 text,
  add column if not exists customer_nid text,
  add column if not exists customer_email text,
  add column if not exists thana text,
  add column if not exists district text,
  add column if not exists sales_representative text,
  add column if not exists collector_name text,
  add column if not exists hisab_rokhok_name text;

create unique index if not exists rental_contracts_form_no_uidx
  on public.rental_contracts(form_no) where form_no is not null;

-- One rental form may contain multiple machines. Keep asset_id for legacy compatibility.
create table if not exists public.rental_contract_assets (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references public.rental_contracts(id) on delete cascade,
  asset_id uuid not null references public.rental_assets(id),
  monthly_rent numeric(14,2) not null check (monthly_rent >= 0),
  issue_date date not null default current_date,
  returned_at date,
  created_at timestamptz not null default now(),
  unique(contract_id, asset_id)
);
alter table public.rental_contract_assets enable row level security;

-- Effective-dated rent changes preserve the amount charged in every past invoice.
create table if not exists public.rental_rate_history (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references public.rental_contracts(id) on delete cascade,
  effective_from date not null,
  monthly_rent numeric(14,2) not null check (monthly_rent >= 0),
  changed_by uuid references public.profiles(id),
  reason text,
  created_at timestamptz not null default now(),
  unique(contract_id, effective_from)
);
alter table public.rental_rate_history enable row level security;

-- A rent payment can be allocated across current and previous invoices (arrears).
create table if not exists public.rental_payment_allocations (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.rental_payments(id) on delete cascade,
  invoice_id uuid not null references public.rental_invoices(id),
  amount numeric(14,2) not null check (amount > 0),
  created_at timestamptz not null default now(),
  unique(payment_id, invoice_id)
);
alter table public.rental_payment_allocations enable row level security;

-- Immutable approval events: collection -> accountant verification -> owner approval.
create table if not exists public.rental_approval_events (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.rental_payments(id),
  stage text not null check (stage in ('collected','accountant_verified','owner_approved','rejected')),
  actor_id uuid not null references auth.users(id),
  actor_role text not null,
  note text,
  created_at timestamptz not null default now()
);
alter table public.rental_approval_events enable row level security;
revoke update, delete on public.rental_approval_events from authenticated, anon;

-- Notification inbox. Outbound email/WhatsApp are queued only after a provider is configured.
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  message text not null,
  category text not null default 'general',
  entity_table text,
  entity_id uuid,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_recipient_created_idx
  on public.notifications(recipient_id, created_at desc);
alter table public.notifications enable row level security;

-- Users can read and mark only their own notifications. Creation is server-side only.
drop policy if exists "read own notifications" on public.notifications;
create policy "read own notifications" on public.notifications
  for select to authenticated using (recipient_id = (select auth.uid()));
drop policy if exists "mark own notifications read" on public.notifications;
create policy "mark own notifications read" on public.notifications
  for update to authenticated using (recipient_id = (select auth.uid()))
  with check (recipient_id = (select auth.uid()));

grant select, insert, update, delete on public.rental_contract_assets, public.rental_rate_history, public.rental_payment_allocations to authenticated;
grant select, insert on public.rental_approval_events to authenticated;
grant select, update on public.notifications to authenticated;

-- Owner-only access for new operational tables until role-specific policies are reviewed.
do $$
declare t text;
begin
  foreach t in array array['rental_contract_assets','rental_rate_history','rental_payment_allocations','rental_approval_events']
  loop
    execute format('drop policy if exists "owner full access" on public.%I', t);
    execute format('create policy "owner full access" on public.%I for all to authenticated using (private.is_owner()) with check (private.is_owner())', t);
  end loop;
end $$;

commit;
