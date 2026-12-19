-- My Water Dispenser & Co. ERP - initial database schema
-- Run in Supabase SQL Editor. Review security policies with your administrator before production use.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'staff' check (role in ('owner','admin','accountant','sales','technician','staff')),
  created_at timestamptz not null default now()
);

create table if not exists public.parties (
  id uuid primary key default gen_random_uuid(),
  party_type text not null check (party_type in ('customer','supplier','both')),
  name text not null, phone text, address text, opening_balance numeric(14,2) not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  sku text unique, name text not null, unit text not null default 'pcs',
  sale_price numeric(14,2) not null default 0, purchase_price numeric(14,2) not null default 0,
  reorder_level numeric(14,3) not null default 0, is_rentable boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(), product_id uuid not null references public.products(id),
  movement_date date not null default current_date,
  movement_type text not null check (movement_type in ('purchase','sale','purchase_return','sales_return','adjustment','rental_out','rental_return')),
  quantity numeric(14,3) not null, reference text, notes text, created_at timestamptz not null default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  transaction_type text not null check (transaction_type in ('purchase','sale','expense','purchase_return','sales_return')),
  transaction_date date not null default current_date,
  memo_no text, party_id uuid references public.parties(id),
  subtotal numeric(14,2) not null default 0, discount numeric(14,2) not null default 0,
  total numeric(14,2) not null default 0, paid numeric(14,2) not null default 0,
  due numeric(14,2) generated always as (total - paid) stored,
  payment_method text check (payment_method in ('cash','bank','bkash','nagad','other')),
  notes text, created_by uuid references public.profiles(id), created_at timestamptz not null default now()
);

create table if not exists public.transaction_items (
  id uuid primary key default gen_random_uuid(), transaction_id uuid not null references public.transactions(id) on delete cascade,
  product_id uuid not null references public.products(id), quantity numeric(14,3) not null,
  rate numeric(14,2) not null, line_total numeric(14,2) generated always as (quantity * rate) stored
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(), expense_date date not null default current_date,
  category text not null, description text, amount numeric(14,2) not null,
  payment_method text not null default 'cash', voucher_no text, created_by uuid references public.profiles(id)
);

create table if not exists public.rental_assets (
  id uuid primary key default gen_random_uuid(), product_id uuid references public.products(id),
  asset_code text unique not null, model_name text not null, serial_no text unique,
  asset_status text not null default 'available' check (asset_status in ('available','rented','service','retired')),
  notes text
);

create table if not exists public.rental_contracts (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.parties(id),
  asset_id uuid not null references public.rental_assets(id), monthly_rent numeric(14,2) not null,
  start_date date not null, billing_day int not null default 1 check (billing_day between 1 and 28),
  due_day int, technician_name text, contract_status text not null default 'active' check (contract_status in ('active','paused','closed')),
  return_date date, notes text, created_at timestamptz not null default now()
);

create table if not exists public.rental_invoices (
  id uuid primary key default gen_random_uuid(), contract_id uuid not null references public.rental_contracts(id),
  billing_month date not null, amount numeric(14,2) not null, paid numeric(14,2) not null default 0,
  due numeric(14,2) generated always as (amount - paid) stored,
  unique(contract_id,billing_month)
);

create table if not exists public.rental_payments (
  id uuid primary key default gen_random_uuid(), invoice_id uuid not null references public.rental_invoices(id),
  payment_date date not null default current_date, amount numeric(14,2) not null,
  payment_method text not null default 'cash', received_by uuid references public.profiles(id), notes text
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(), employee_code text unique, full_name text not null,
  phone text, address text, job_title text, join_date date, salary numeric(14,2) not null default 0,
  employment_status text not null default 'active' check (employment_status in ('active','inactive','left'))
);

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id),
  attendance_date date not null, status text not null check (status in ('present','absent','late','leave','half_day')),
  check_in time, check_out time, notes text, unique(employee_id,attendance_date)
);

create table if not exists public.payroll (
  id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id),
  payroll_month date not null, base_salary numeric(14,2) not null, allowance numeric(14,2) not null default 0,
  deduction numeric(14,2) not null default 0, advance_adjustment numeric(14,2) not null default 0,
  net_pay numeric(14,2) generated always as (base_salary + allowance - deduction - advance_adjustment) stored,
  paid numeric(14,2) not null default 0, payment_date date, payment_method text,
  unique(employee_id,payroll_month)
);

create table if not exists public.employee_advances (
  id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id),
  advance_date date not null default current_date, amount numeric(14,2) not null,
  paid_back numeric(14,2) not null default 0, notes text
);

create table if not exists public.service_jobs (
  id uuid primary key default gen_random_uuid(), customer_id uuid references public.parties(id),
  asset_id uuid references public.rental_assets(id), job_date date not null default current_date,
  issue text not null, technician_id uuid references public.employees(id),
  status text not null default 'open' check (status in ('open','assigned','in_progress','completed','cancelled')),
  service_charge numeric(14,2) not null default 0, parts_cost numeric(14,2) not null default 0, notes text
);

create table if not exists public.cash_accounts (
  id uuid primary key default gen_random_uuid(), account_name text not null,
  account_type text not null check (account_type in ('cash','bank','bkash','nagad','other')),
  opening_balance numeric(14,2) not null default 0, is_active boolean not null default true
);

create table if not exists public.cash_entries (
  id uuid primary key default gen_random_uuid(), account_id uuid not null references public.cash_accounts(id),
  entry_date date not null default current_date, direction text not null check (direction in ('in','out','transfer')),
  amount numeric(14,2) not null, source_type text, source_id uuid, description text,
  created_by uuid references public.profiles(id)
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(), user_id uuid references auth.users(id),
  action text not null, table_name text not null, record_id uuid, created_at timestamptz not null default now()
);

-- Enable RLS. Add role-aware policies before exposing data to client users.
do $$ declare t text; begin
  foreach t in array array['profiles','parties','products','stock_movements','transactions','transaction_items','expenses','rental_assets','rental_contracts','rental_invoices','rental_payments','employees','attendance','payroll','employee_advances','service_jobs','cash_accounts','cash_entries','audit_logs']
  loop execute format('alter table public.%I enable row level security',t); end loop;
end $$;

-- IMPORTANT: No permissive policies are created here intentionally.
-- Configure authenticated read/write policies based on your employee roles before launch.
