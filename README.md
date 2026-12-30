# Dark Side

Dark Side is a standalone Next.js app for discovering independent videos and games. The home page currently uses clearly marked sample content; its public cards render without Supabase credentials.

## Local setup

1. Install Node.js 20+ and pnpm.
2. From this directory, run `pnpm install`.
3. Copy `.env.example` to `.env.local` only when configuring a Supabase project. Public discovery demo content works without it.
4. Run `pnpm dev` and open `http://localhost:3000`.

`NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` are browser-safe project settings. If either is missing, the app stays in demo mode and client factories return `null`. The app uses request-scoped SSR clients with the anon key and user session; it does not need a service-role key. Never put service-role keys or JWT secrets in `NEXT_PUBLIC_` variables or commit them.

## Local Supabase

1. Install and start the local Supabase stack with `pnpm supabase start` (Docker required).
2. Copy the API URL and anon key printed by the CLI into `.env.local` as `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`.
3. Apply migrations with `pnpm supabase db reset`; this creates the schema, indexes, and RLS policies from `supabase/migrations`.
4. Stop the local stack with `pnpm supabase stop` when finished.

The database uses `profiles.role` as the authoritative admin role. Profile updates are scoped to the signed-in user and a database trigger prevents users from changing their own role or status. Administrators can change access through the `admin_set_profile_access` RPC. RLS restricts public content reads to published videos and games; owners can manage drafts, while admins manage publication status and published content. Interaction writes are scoped to their owning user.

## Deploy to Vercel

Import this standalone `Dark-Side` directory as a new Vercel project. Vercel detects Next.js automatically; set environment variables in the project dashboard for each deployment environment. Deploy without Supabase settings to preview the demo experience. Connect the Supabase project and migrations in a later setup step before enabling persistent accounts or content management. Never use production secrets in preview deployments unless intended.

## Project structure

- `src/app`: App Router pages and global visual tokens
- `src/components`: reusable navigation, section headings, and typed video/game cards
- `supabase/migrations`: core schema, indexes, and row level security policies
- `.env.example`: names and placeholders only; no credentials
