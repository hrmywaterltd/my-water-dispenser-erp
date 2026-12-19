# My Water Dispenser & Co. ERP — Starter

This is a responsive Progressive Web App starter for iPad, Android and Windows. It uses one web app rather than three separate applications.

## Included modules
- Daily purchase and daily sales
- Monthly rental customer/contracts/invoices/payments
- Daily expenses
- Inventory and stock movements
- Customer and supplier ledger foundation
- Cash, bank, bKash and Nagad account foundation
- Service and maintenance jobs
- Employee profiles, attendance, advances and payroll
- Returns and profit/loss reporting (module placeholders)

## Current feature-branch work
This branch now includes:
- Five-card minimal dashboard and removal of the dedicated Profit & Loss navigation.
- Notification inbox with per-user in-app, email and WhatsApp preferences.
- Event-triggered in-app alerts for new sales/purchases, attendance changes, rent collections and approval steps. Email/WhatsApp delivery requests are queued with `needs_configuration` until secure server-side providers are configured.
- Multi-machine rental form entry, combined monthly rent, effective-dated rent history table, arrears allocation table, approval event history and role-gated accountant/owner approval actions.
- Detailed report workspace with employee attendance month/year views, rental ledger, customer/supplier transaction ledgers, direct View Report actions and A4 print styles.

**Not production-ready yet:** these additive migrations have not been applied to Supabase; no email or WhatsApp provider worker/credentials are configured; scheduled due-date reminders are not yet implemented; staff access policies for the full existing ERP need a complete role-by-role security review; the app build and end-to-end workflows still require testing. Do not use for live financial operations until the migrations are reviewed/applied in a staging environment, role access is validated, providers are configured and testing passes.

## Run locally
1. Install Node.js LTS.
2. Extract this ZIP.
3. In the project folder run `npm install`.
4. Copy `.env.example` to `.env` and fill in your Supabase project URL and anon key.
5. Run `npm run dev`.

Without Supabase credentials, the starter opens in setup mode and does not save shared business records.

## Supabase setup
1. Create a Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. Configure role-aware Row Level Security policies before inviting staff.
4. Copy Project URL and anon/public key into `.env`.
5. Never put the Supabase service-role key in frontend code.

The SQL is an initial schema. Have the owner/accountant verify opening balances, VAT/tax treatment, invoice numbering, rental billing rules and accounting treatment before production use.

## Deploy
- Push the project to a private GitHub repository.
- Connect the repository to Cloudflare Pages (Vite build command: `npm run build`; output directory: `dist`).
- Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` as Cloudflare Pages environment variables.
- Use the deployed HTTPS URL to install the PWA:
  - iPad: Safari → Share → Add to Home Screen.
  - Android: Chrome → menu → Install app / Add to Home screen.
  - Windows: Edge or Chrome → install icon in address bar / Apps → Install this site as an app.

## Free-tier note
Supabase and Cloudflare offer free tiers subject to quotas and changing terms. A custom domain, business email, backups beyond included limits, or higher usage may cost money. Free tiers are not a guarantee of permanent zero cost.
