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

## Conventions

- One numbered file per change in `migrations/`, created via
  `supabase migration new <name>` so the team stays in sync.
- Requirement traceability (FR-XXX / NFR-XXX) is recorded in migration
  comments — keep that habit.
- `config.jsonc` holds local dev settings (e.g. auth behaviour); production
  auth settings live in the project dashboard.
