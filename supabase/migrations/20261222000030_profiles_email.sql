-- Admin panel: expose user email on profiles for user management
-- (FR-ADM-06/07 search/filter + reports FR-ADM-15/16). Email lives in
-- auth.users, which only the service role can read; replicating it onto the
-- admin-readable profiles row keeps the panel queries simple.
-- Privacy: email stays behind the existing profiles RLS (own row or admin).

alter table public.profiles add column email text;

-- Backfill existing users.
update public.profiles p
set email = u.email
from auth.users u
where p.id = u.id and p.email is null;

-- New signups: store the email too (same trigger, one added column).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  base_name text;
  nicknames text[] := array['Buddy', 'Mochi', 'Luna', 'Coco', 'Milo',
                            'Bella', 'Oreo', 'Peanut', 'Nala', 'Toby'];
begin
  base_name := coalesce(nullif(new.raw_user_meta_data ->> 'display_name', ''), '');
  if base_name = '' then
    base_name := nicknames[1 + floor(random() * array_length(nicknames, 1))::int]
                 || '-' || floor(random() * 9000 + 1000)::int;
  end if;
  insert into public.profiles (id, display_name, photo_url, email)
  values (new.id, base_name, new.raw_user_meta_data ->> 'avatar_url', new.email);
  return new;
end;
$$;
