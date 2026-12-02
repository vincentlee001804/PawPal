-- PostgREST role grants. RLS policies gate rows; without these privileges the
-- API returns 42501 "permission denied" before RLS is even consulted.
-- (Found during first end-to-end test; new-project tables created via CLI
--  migrations do not inherit the dashboard's automatic grants.)
--
-- Directory tables are readable by any API role; RLS still requires a
-- signed-in user and active rows (FR-ADM-09). Owner data is accessible only
-- to the authenticated role and remains owner-scoped via RLS (NFR-SEC-01).

grant usage on schema public to anon, authenticated;

grant select on public.service_categories,
                public.locations,
                public.pet_services
  to anon, authenticated;

grant select, insert, update, delete on public.profiles,
                public.pets,
                public.care_activities,
                public.care_occurrences,
                public.appointments,
                public.vaccination_records,
                public.record_attachments,
                public.mobile_notification_history
  to authenticated;

grant select, insert on public.admin_notifications to authenticated;

-- identity columns on service_categories / locations
grant usage on all sequences in schema public to authenticated;
