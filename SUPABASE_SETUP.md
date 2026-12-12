# Midnight Store — Supabase connection

This repository is prepared for one Supabase project dedicated to Midnight Store.

## 1. Create the Supabase project (your part)

1. Sign in to the **Midnight Store** Supabase account.
2. Create one project in the **Midnight-Store** organization. Choose a strong database password and save it securely.
3. Wait until the project status is healthy/ready.
4. Open **Project Settings → API Keys** (or the project's **Connect** dialog).
5. Copy the **Project URL** and the **Publishable key** (starts with `sb_publishable_`). Do not use a secret/service-role key in the website.

## 2. Connect the website

Edit `supabase-config.js` in GitHub and replace the two empty values:

- `url`: your Project URL, e.g. `https://PROJECT_REF.supabase.co`
- `publishableKey`: your `sb_publishable_...` key

Commit the change. The publishable key is designed for browser use; database Row Level Security still protects records. Never put a database password, personal access token, secret key, or service-role key in this file.

## 3. Add GitHub Actions secrets (your part)

In the GitHub repository open **Settings → Secrets and variables → Actions → New repository secret**. Add:

| Secret name | Value |
| --- | --- |
| `SUPABASE_ACCESS_TOKEN` | A Supabase personal access token with permission to manage this project |
| `SUPABASE_DB_PASSWORD` | The database password chosen when creating this project |

Do not paste either secret into chat, source code, issues, or commit messages.

## 4. Deploy the database schema

1. Open the repository's **Actions** tab.
2. Select **Connect Midnight Store Supabase**.
3. Click **Run workflow**.
4. Enter the Supabase project reference (the part after `/project/` in the dashboard URL).
5. Select **APPLY** and run it.

The workflow installs the Supabase CLI, validates the migration folder, applies the committed SQL migrations, and prints the migration status. Selecting **CANCEL** does not deploy anything.

## 5. Enable the Data API for the app

For newly created Supabase projects, the `public` schema may not be exposed to the Data API by default. In the Supabase Dashboard open **Project Settings → API → Data API** and ensure `public` is listed as an exposed schema. Keep Row Level Security enabled; the migration already enables RLS and grants the authenticated role only the required table permissions.

## 6. Verify

- The workflow must finish successfully.
- In Supabase **Table Editor**, confirm the Midnight Store tables exist.
- In **Storage**, confirm the private `midnight-private` bucket exists.
- In **Authentication → Users**, create/test an account from the website.
- Confirm the user can only access their own records.

## Important security notes

- The website uses only the public publishable key. That key is expected to be visible in browser code.
- Keep the database password and Supabase access token in GitHub Actions secrets only.
- Never add a Supabase secret/service-role key to this static website.
- This workflow is manual; pushing ordinary website changes will not automatically alter the database.
- Cloudflare deployment is a separate connection. This setup does not add Cloudflare credentials or change the existing Cloudflare deployment.
