-- Admin panel backend support.
-- Traceability: FR-ADM-06/07 (account status), FR-ADM-08 (admin pet access
-- view-only), FR-ADM-15/16 (reports data), FR-ADM-18/19 (admin notifications
-- + 7-day retention), FR-AUTH-11 (admin deactivation path).

-- ---------------------------------------------------------------------------
-- Account status: admins activate/deactivate pet-owner accounts (FR-ADM-06/07).
-- Enforcement of a deactivated account is the Edge Function admin-set-user-status
-- (auth.admin ban + session revocation, service-role server-side); this column
-- is the panel-visible status and must not be self-service.
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column is_active boolean not null default true;

-- Only admins may flip is_active (RLS is row-level, not column-level, so a
-- trigger guards the column: an owner updating their own row keeps the
-- status). auth.uid() is null for the service-role client (the
-- admin-set-user-status Edge Function syncing the status after an auth
-- ban), which is trusted and allowed.
create or replace function public.guard_profile_is_active()
returns trigger
language plpgsql
as $$
begin
  if new.is_active is distinct from old.is_active
     and auth.uid() is not null
     and not public.is_admin() then
    raise exception 'Only admins can change account status';
  end if;
  return new;
end;
$$;

create trigger profiles_guard_is_active
  before update on public.profiles
  for each row execute function public.guard_profile_is_active();

-- ---------------------------------------------------------------------------
-- Admin view-only access to owner data (FR-ADM-08; FR-ADM-07 "view their
-- pets"; FR-ADM-15/16 report aggregates). Read-only: no insert/update/delete.
-- ---------------------------------------------------------------------------
create policy pets_admin_select on public.pets for select
  using (public.is_admin());
create policy appointments_admin_select on public.appointments for select
  using (public.is_admin());
create policy vaccination_records_admin_select
  on public.vaccination_records for select
  using (public.is_admin());

-- ---------------------------------------------------------------------------
-- Admin notifications: new registrations + new listings (FR-ADM-18/19),
-- 7-day retention. The sweep runs inside the trigger so no external cron is
-- needed — each new event prunes its own history.
-- ---------------------------------------------------------------------------
create or replace function public.notify_admins()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_table_name = 'profiles' then
    insert into public.admin_notifications (title, description)
    values ('New registration',
            coalesce(new.display_name, 'A new pet owner') || ' joined PawPal.');
  elsif tg_table_name = 'pet_services' then
    insert into public.admin_notifications (title, description)
    values ('New listing', 'Listing added: ' || new.name);
  end if;

  -- Retention: admin notification history 7 days (AGENTS.md hard rule 9).
  delete from public.admin_notifications
  where created_at < now() - interval '7 days';

  return new;
end;
$$;

create trigger profiles_notify_admins
  after insert on public.profiles
  for each row execute function public.notify_admins();

create trigger pet_services_notify_admins
  after insert on public.pet_services
  for each row execute function public.notify_admins();
