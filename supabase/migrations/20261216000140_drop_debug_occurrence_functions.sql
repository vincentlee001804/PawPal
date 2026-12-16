-- Diagnostics complete (the "missing schedules" investigation confirmed
-- the data was present; the app was serving a stale fetch). Remove the
-- temporary functions.
drop function if exists public.debug_activity_owners();
drop function if exists public.debug_occurrence_details();
