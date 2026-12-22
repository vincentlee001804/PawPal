-- service_role grants for Edge Functions.
-- Traceability: NFR-SEC-03 (service-role server-side only), FR-ADM-06/07
-- (admin-set-user-status reads/syncs profiles), FR-ADM-15/16 (report data
-- for future server-side exports).
--
-- The initial api_grants migration granted the app tables to anon and
-- authenticated only; tables created by migrations do not pick up the
-- dashboard's default privileges for service_role, so Edge Functions
-- running with the service-role key got 42501 on public.profiles.

grant select, update on public.profiles to service_role;
grant select on public.pets,
                public.appointments,
                public.vaccination_records
  to service_role;
