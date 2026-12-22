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

## Notes

- Sign-in is email/password. Non-admin accounts are refused after sign-in
  (FR-AUTH-12: Google auth alone never grants admin).
- The service-role key never appears here — sensitive operations go through
  the `admin-set-user-status` Edge Function (AGENTS.md hard rule 1).
- Session signs out after 60 minutes of inactivity (FR-ADM-20).
- Admin notification history is read-only in the UI; 7-day retention is
  enforced by the database trigger (FR-ADM-18/19).
