-- Temporary diagnostics (final): occurrence details with times and
-- exclusion flags. Dropped immediately after use.
create or replace function public.debug_occurrence_details()
returns jsonb
language sql security definer set search_path = public
as $$ select jsonb_build_object(
  'occurrences', (select coalesce(jsonb_agg(x), '[]') from (
     select jsonb_build_object(
       'due', due_at, 'excluded', is_excluded, 'activity', activity_id,
       'owner', owner_id) as x
     from public.care_occurrences
     where due_at > now() - interval '1 day'
     order by due_at limit 12) t)
) $$;
