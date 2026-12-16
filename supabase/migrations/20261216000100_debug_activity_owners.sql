-- Temporary diagnostics (continued): which owners own which activities,
-- and are today's occurrences present? Dropped immediately after use.
create or replace function public.debug_activity_owners()
returns jsonb
language sql security definer set search_path = public
as $$ select jsonb_build_object(
  'owners', (select jsonb_agg(distinct owner_id) from public.care_activities),
  'activities', (select coalesce(jsonb_agg(x), '[]') from (
     select jsonb_build_object('title', title, 'owner', owner_id,
            'created', created_at) as x
     from public.care_activities order by created_at desc) t),
  'occurrences_today', (select count(*) from public.care_occurrences
     where due_at::date = now()::date),
  'occurrence_dates', (select coalesce(jsonb_agg(distinct due_at::date order by due_at::date), '[]')
     from public.care_occurrences where due_at > now())
) $$;
