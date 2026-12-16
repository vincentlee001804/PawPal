-- Temporary diagnostics: what care activities exist? Used once to
-- distinguish "user deleted the rows" from a display bug. Dropped in
-- the follow-up migration immediately after use.
create or replace function public.debug_activity_counts()
returns jsonb
language sql security definer set search_path = public
as $$ select jsonb_build_object(
  'activities', (select count(*) from public.care_activities),
  'occurrences', (select count(*) from public.care_occurrences),
  'future_occurrences', (select count(*) from public.care_occurrences where due_at > now()),
  'sample_titles', (select coalesce(jsonb_agg(title), '[]') from (
     select title from public.care_activities order by created_at desc limit 5) t)
) $$;
