-- Temporary diagnostics: aggregate pet counts per owner so we can verify
-- whether a teammate's saves reached the database without exposing rows.
-- Dropped in the follow-up migration immediately after use.
create or replace function public.debug_pet_counts()
returns table(owner_id uuid, pet_count bigint, latest timestamptz)
language sql security definer set search_path = public
as $$ select owner_id, count(*), max(created_at) from public.pets group by owner_id $$;
