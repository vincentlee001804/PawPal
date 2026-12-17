-- Temporary diagnostics (retry after the create+drop raced): what do the
-- Eatt rows/occurrences look like after the failed edit? Dropped after use.
create or replace function public.debug_eatt()
returns jsonb
language sql security definer set search_path = public
as $$ select jsonb_build_object(
  'activities', (select coalesce(jsonb_agg(row_to_json(t)), '[]') from (
     select title, pet_id, recurrence, starts_at, updated_at
     from public.care_activities where title ilike 'eat%' order by updated_at desc limit 5) t),
  'recent_occurrences', (select coalesce(jsonb_agg(row_to_json(t)), '[]') from (
     select activity_id, due_at, status, is_excluded
     from public.care_occurrences
     where due_at::date = now()::date and due_at::time between '13:00' and '15:00'
     order by due_at limit 10) t)
) $$;
