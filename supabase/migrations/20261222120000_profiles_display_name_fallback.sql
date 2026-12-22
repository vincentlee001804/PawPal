-- Google signups: display_name fallback to full_name.
-- Google OAuth metadata carries `full_name`, not `display_name`, so
-- handle_new_user generated fallback nicknames ("Oreo-6292") for Google
-- users while the app greeting shows their real name from auth metadata —
-- the panel and the app disagreed about who a user was.

-- New signups: prefer display_name, fall back to full_name, then nickname.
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
  base_name := coalesce(
    nullif(new.raw_user_meta_data ->> 'display_name', ''),
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    '');
  if base_name = '' then
    base_name := nicknames[1 + floor(random() * array_length(nicknames, 1))::int]
                 || '-' || floor(random() * 9000 + 1000)::int;
  end if;
  insert into public.profiles (id, display_name, photo_url, email)
  values (new.id, base_name, new.raw_user_meta_data ->> 'avatar_url', new.email);
  return new;
end;
$$;

-- Backfill existing accounts whose display_name is an auto-generated
-- nickname (Name-####) and whose Google metadata has a real full_name.
update public.profiles p
set display_name = nullif(u.raw_user_meta_data ->> 'full_name', '')
from auth.users u
where p.id = u.id
  and p.display_name ~ '^[A-Za-z]+-[0-9]{4}$'
  and nullif(u.raw_user_meta_data ->> 'full_name', '') is not null;
