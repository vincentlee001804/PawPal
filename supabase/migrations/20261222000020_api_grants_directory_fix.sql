-- Fix api_grants: the directory catalogue tables are readable by anon so
-- unsigned clients reach RLS (which still requires a signed-in user and
-- active rows, FR-ADM-09); previously granted to anon + authenticated, but
-- CLI-created tables only got these explicit grants, so authenticated was
-- blocked with 42501 before RLS was consulted (same failure mode the
-- original api_grants migration fixed for the app tables).
-- Traceability: FR-EXP-01/11, FR-ADM-09/12/13.

grant select on public.service_categories,
                public.locations,
                public.pet_services
  to authenticated;

-- INSERT/UPDATE/DELETE on the admin-maintained directory tables: granted to
-- authenticated so admins reach their is_admin() RLS policies; non-admin
-- rows are still rejected by RLS (NFR-SEC-02).
grant insert, update, delete on public.service_categories,
                public.locations,
                public.pet_services
  to authenticated;

-- identity columns on service_categories / locations
grant usage on all sequences in schema public to authenticated;
