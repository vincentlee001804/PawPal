# Supabase backend

Migrations in `migrations/` define the full PawPal schema, RLS policies,
Storage bucket and auth hook. They are applied with the Supabase CLI — never
edit the database by hand in the dashboard without recording the change here
(AGENTS.md working conventions).

## Setup

1. Install the CLI: `npm install -g supabase` (team: v3.5.0).
2. `supabase login` (needs a personal access token from the dashboard).
3. Ask Vincent for an invite to the PawPal project, then:
   `supabase link --project-ref <project-ref>`
4. Apply pending migrations: `supabase db push`
5. (Optional) Local stack for testing: `supabase start` — requires Docker.

## Admin operations (FR-AUTH-10/11/12, FR-ADM-06/07)

Admin accounts are created by the development team through Supabase only —
there is no in-app or in-panel admin registration, and Google sign-in always
creates a plain `owner` account.

**Make a user an admin** (dashboard SQL editor or `psql`):

```sql
update public.profiles set role = 'admin' where id = '<user-uuid>';
```

**Activate / deactivate a pet-owner account**: from the admin panel, which
calls the `admin-set-user-status` Edge Function (verifies the caller is an
admin, bans/unbans the user, revokes their sessions, syncs
`profiles.is_active`). Deploy or redeploy it with:

```sh
supabase functions deploy admin-set-user-status
```

The service-role key is injected by Supabase as a function secret — never put
it in the browser admin client or the Flutter app (hard rule 1).

## Conventions

- One numbered file per change in `migrations/`, created via
  `supabase migration new <name>` so the team stays in sync.
- Requirement traceability (FR-XXX / NFR-XXX) is recorded in migration
  comments — keep that habit.
- `config.jsonc` holds local dev settings (e.g. auth behaviour); production
  auth settings live in the project dashboard.
