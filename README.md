# SOSync Supabase Setup Guide

These SQL scripts are **strictly separate** from the Fee Management SQL scripts (`supabase/01_schema.sql`, `supabase/02_rls_policies.sql`, `supabase/03_seed_and_rls_verification.sql`).

## 1. Execution Order in Supabase Dashboard → SQL Editor

Run the scripts in this exact order:

1. `supabase/sosync/01_sosync_schema.sql` — Creates all 12 ER diagram tables (`sosync_users`, `locations`, `agencies`, `officers`, `medical_facilities`, `hospital_availability`, `ambulances`, `emergencies`, `responses`, `routes`, `notifications`, `status_history`) plus `hospital_requests`, indexes, `updated_at` triggers, and `on_sosync_auth_user_created`.
2. `supabase/sosync/02_sosync_rls_policies.sql` — Enables RLS on all 13 tables, defines role helpers and `approve_sosync_officer(...)`, configures policies, and adds core live tables to `supabase_realtime`.
3. `supabase/sosync/03_sosync_seed_data.sql` — Idempotently seeds Chandigarh locations, agencies, officers, hospitals, availability, ambulances, emergencies, responses, routes, status history, and notifications.
4. `supabase/sosync/04_sosync_storage.sql` — Creates the `hospital-images` Storage bucket and `storage.objects` RLS policies.

## 2. Manual Steps in Supabase Dashboard

1. **Create First Admin User:**
   - Register an account via `/register` (or **Authentication → Users → Add user**).
   - Run in SQL Editor:
     ```sql
     UPDATE public.sosync_users
     SET role = 'admin', approval_status = 'approved'
     WHERE email = 'your-admin@example.com';
     ```
2. **Approve Officer Applications:**
   - Officers apply via `/officer-register` (stored in `public.officers` with `approval_status = 'pending'`).
   - Sign in as an `admin` and visit `/admin` (or call `SELECT public.approve_sosync_officer('<officer_id>', 'approved', 'dispatcher');`).
3. **Upload AI-Generated Illustrative Hospital Images:**
   - Open **Storage → hospital-images** and upload the 4 files from `public/hospital-illustrations/`:
     - `pgimer-illustration.png`
     - `gmch-illustration.png`
     - `fortis-illustration.png`
     - `max-illustration.png`
   - Run the `UPDATE public.medical_facilities SET image_url = ...` statements at the bottom of `04_sosync_storage.sql` with your Supabase project reference.
