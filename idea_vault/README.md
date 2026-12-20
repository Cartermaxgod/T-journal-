# IDEA VAULT — Cloud-synced writing journal

This is the deployable, cloud-enabled version of IDEA VAULT. It uses Supabase Auth (email magic links), Postgres, and Row Level Security.

## What persists where

- **Vercel (hosting):** keeps the website online at a stable URL.
- **Supabase (database):** stores journal entries in the cloud, attached to the signed-in user.
- **Browser:** remembers the Supabase project URL and public anon/publishable key on each device. Each device needs this one-time connection setup.

## 1. Create the cloud database

1. Create a project at https://supabase.com/.
2. Open **SQL Editor** in the Supabase dashboard.
3. Paste the complete contents of `schema.sql` and run it.
4. In **Project Settings → API** (or **Connect**), copy the Project URL and the public anon/publishable key. Never use the `service_role` secret key in the browser.

## 2. Test locally

1. Open `index.html` in a modern browser.
2. Enter the Supabase Project URL and public anon/publishable key.
3. Enter your email when prompted and open the magic sign-in link.
4. Your first entry, **“Reaching $11K balance in the next 21 days”**, is inserted into the signed-in account if it is not already there.

## 3. Host permanently on Vercel

1. Create or sign in to https://vercel.com/.
2. Create a new project and import a GitHub repository containing `index.html` and `schema.sql`, or use Vercel's supported static deployment workflow.
3. Set the project framework preset to **Other** (static site); leave the build command empty and set the output directory to `.`.
4. Deploy. Vercel gives you a stable `*.vercel.app` URL.
5. In Supabase, open **Authentication → URL Configuration**:
   - Set **Site URL** to your deployed Vercel URL.
   - Add that same URL (and any custom domain URL) to **Redirect URLs**.
6. Open the deployed site and connect Supabase once on each device. Sign in using the same email to see the same journal.

## Security

- Only the public anon/publishable key belongs in the browser.
- `schema.sql` enables Row Level Security. Each authenticated user can only read, create, update, and delete their own entries.
- Do not publish a Supabase `service_role` key.
- Keep a database backup/export periodically.

## Notes

The app is a static HTML/CSS/JS site; no build step is required. The Supabase JS client is loaded from jsDelivr. The included SQL creates the table and policies.
