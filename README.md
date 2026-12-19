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

## Important status
This package is a **starter build**, not a completed production ERP. The dashboard and navigation run, and the SQL schema establishes the initial data model. Transaction entry screens, approval workflows, role permissions, automated stock posting, rental invoice generation, reports, backups and audit controls still need implementation and testing. Do not enter live financial data until those are completed.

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
