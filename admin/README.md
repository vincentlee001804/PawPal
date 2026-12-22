# PawPal Admin Panel

Web admin panel for the PawPal backend (FR-ADM-01..21). React 18 + TypeScript
+ Vite + Material UI, styled with the PawPal warm palette from `docs/STYLE.md`.

## Run

```sh
cp .env.example .env   # fill VITE_SUPABASE_URL + VITE_SUPABASE_ANON_KEY
npm install
npm run dev            # http://localhost:5173
```

`npm run build` must pass before merging (definition of done).

## Deploy

Auto-deploys to Vercel (Hobby) on every merge to `main`; PRs get preview
deployments. Project root is this `admin/` directory (set in the Vercel
project's Root Directory setting). Production URL and env vars
(`VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`) live in the Vercel project
settings — never commit `.env`. After deploying to a new domain, add it in
Supabase → Authentication → URL Configuration so OAuth can redirect back.

## Notes

- Sign-in is email/password. Non-admin accounts are refused after sign-in
  (FR-AUTH-12: Google auth alone never grants admin).
- The service-role key never appears here — sensitive operations go through
  the `admin-set-user-status` Edge Function (AGENTS.md hard rule 1).
- Session signs out after 60 minutes of inactivity (FR-ADM-20).
- Admin notification history is read-only in the UI; 7-day retention is
  enforced by the database trigger (FR-ADM-18/19).
