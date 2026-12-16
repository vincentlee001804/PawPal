-- Reload the PostgREST schema cache so newly created RPCs are callable.
select pg_notify('pgrst', 'reload schema cache');
