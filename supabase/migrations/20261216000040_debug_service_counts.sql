-- Temporary diagnostics: row counts for the Explore directory, used once
-- to verify the seed migration landed. Dropped in the follow-up migration
-- immediately after use.
create or replace function public.debug_service_counts()
returns jsonb
language sql security definer set search_path = public
as $$ select jsonb_build_object(
  'categories', (select count(*) from public.service_categories),
  'locations', (select count(*) from public.locations),
  'services', (select count(*) from public.pet_services),
  'active_services', (select count(*) from public.pet_services where is_active),
  'recommended', (select count(*) from public.pet_services where is_recommended)
) $$;
