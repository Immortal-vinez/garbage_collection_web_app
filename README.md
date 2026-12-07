# Garbage collection app

## Supabase backend

The app uses Supabase Auth and the `app_documents` table for shared accounts,
profiles, pickups, subscription plans and requests, schedules, service areas,
categories, and waste issues. Row Level Security is enabled for the table; do
not disable it or put a service-role key in the Flutter app.

### Configure a Supabase project

1. In the Supabase SQL Editor, run
   `supabase/migrations/20261206100000_initial_backend.sql`.
2. Enable email/password sign-in in **Authentication > Providers**. Set the
   **Site URL** and allowed redirect URLs to the deployed web-app origin so
   password recovery can return to the app.
3. Register your intended administrator account through the app. Then promote
   that account from the SQL Editor, replacing the email below:

   ```sql
   update public.app_documents
   set payload = jsonb_set(payload, '{role}', '"admin"'::jsonb)
   where collection = 'users'
     and payload ->> 'email' = 'admin@example.com';
   ```

   The app intentionally does not make the first public signup an admin.
4. Edit the root `.env` file and set `SUPABASE_PUBLISHABLE_KEY` from
   **Project Settings > API Keys**. `SUPABASE_URL` is already set for this
   project. If `.env` is missing, copy `.env.example` to `.env` first.
   The `.env` file is bundled into Flutter web assets, so it is public in the
   deployed app. Add only the URL and publishable/anon key—never a secret or
   service-role key.

   ```powershell
   flutter run -d chrome
   ```
5. Build the production web bundle and deploy it to Vercel:

   ```powershell
   flutter build web --release
   npx vercel deploy build/web --prod
   ```

   Vercel must be logged in first with `npx vercel login`.

Existing SQLite data stays on the device/browser where it was created; this
change does not upload or merge local accounts or records. Supabase Realtime
must remain enabled for `app_documents` (the migration adds it to the
`supabase_realtime` publication).

## Local development and tests

Automated tests configure an in-memory SQLite database and do not need Supabase
credentials. `.env` is ignored by Git; `.env.example` is the safe template.
For web builds, the generated `web/sqlite3.wasm` and `web/sqflite_sw.js` files
are still used by tests that exercise the local database; regenerate them after
upgrading `sqflite_common_ffi_web` with
`dart run sqflite_common_ffi_web:setup`.

## Accounts and collectors

Customers can request subscriptions from an active plan. Administrators assign
a service-area schedule, manage users and plans, and approve or reject
subscription requests. An administrator can promote a user to collector from
**Admin > Users**, then assign that collector to a pickup from **Admin >
Pickups**. Password resets are sent by email.
