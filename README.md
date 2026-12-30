# LustGameMod

LustGameMod is a Next.js app for discovering games and videos, with a protected administration console and a user notification center. Public pages can render sample content when Supabase is not configured. Account, admin, license, and announcement features require the Supabase schema and environment settings below.

## Local development

1. Install Node.js 20 or newer and pnpm 10.
2. Run `pnpm install` at the repository root.
3. Copy `.env.example` to `.env.local` and configure the values for your Supabase project.
4. Run `pnpm dev` and open `http://localhost:3000`.

`NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` are public client settings. `SUPABASE_SERVICE_ROLE_KEY` is only used by the server to send administrator invitations. Never prefix it with `NEXT_PUBLIC_` or commit its value. Set `NEXT_PUBLIC_SITE_URL` to the site's exact origin so signup and invitation callbacks use the correct host.

## Supabase setup

1. Create or connect a Supabase project and configure its Auth email and TOTP options.
2. Apply all migrations in `supabase/migrations` in order. Migration `0013_admin_security_rbac.sql` adds RBAC, MFA sessions and recovery codes, license data, announcements, audit/security events, settings, and maintenance mode.
3. Create a confirmed Auth account for the first administrator.
4. In `supabase/bootstrap-admin.sql`, replace the example email with that account's exact email and run the script once in the Supabase SQL editor. It grants the first `super_admin` role.
5. Sign in, open `/admin`, and finish TOTP enrollment. Store the recovery codes shown after setup.
6. Set the public Supabase URL and anon key in Vercel Preview and Production. Set the service role key only as a server environment variable if administrator email invitations are needed.

The app uses Supabase Auth for password hashing, request-scoped sessions, and database RLS. Administrative operations also check permissions inside Postgres functions. The complete license key is returned once at generation; only its hash and a short masked prefix/suffix are stored.

## Vercel

The Vercel project uses the repository's `src` directory as its Next.js root. Git pushes to `codex/lustgamemod-platform` create preview deployments. Keep the feature branch separate from the production branch until the preview and database migration are ready.

The Vercel root has its own package and Next configuration so the existing repository layout can be used by the linked project. Keep `src/package.json`, `src/pnpm-lock.yaml`, `src/next.config.ts`, and `src/vercel.json` in sync with root build dependencies/configuration when changing them.

## Important routes

- `/admin`: dashboard overview
- `/admin-preview`: read-only layout preview with zeroed metrics until Supabase is connected
- `/admin/games/[id]`: dedicated full-page game editor
- `/admin/users`: searchable user directory and account status
- `/admin/licenses`: key management
- `/admin/admins`: administrator roles and granular permissions
- `/admin/audit` and `/admin/security`: audit and security center
- `/admin/notifications`: announcement management
- `/notifications`: user notification center
- `/licenses`: redeem and view account licenses

The section 14 text in the original request ended after “Session sett…”. The implemented settings cover site name, maintenance mode, registration, license types, admin session length, login attempt limit, and lock duration.
