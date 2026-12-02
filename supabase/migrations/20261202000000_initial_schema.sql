-- PawPal initial schema: tables, RLS, storage, triggers.
-- Traceability: FR-AUTH-07/09/10, FR-PET-01..11, FR-SCH-01..14, FR-REC-01..11,
-- FR-FILE-06/08, FR-EXP-01/08/12/17, FR-ADM-02/09/14, FR-NOT-04/05, FR-ADM-18/19,
-- NFR-SEC-01..05. Weight tracking intentionally absent (FR-PET-07/08 are Future).

-- Updated-at trigger helper (defined before tables; references nothing).
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- profiles (FR-AUTH-07; role supports FR-AUTH-10/12 and FR-ADM-02)
-- ---------------------------------------------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  role        text not null default 'owner' check (role in ('owner', 'admin')),
  display_name text,
  photo_url   text,
  phone       text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------------
-- pets (FR-PET-01..11; weight tracking excluded per FR-PET-03/07/08)
-- ---------------------------------------------------------------------------
create table public.pets (
  id               uuid primary key default gen_random_uuid(),
  owner_id         uuid not null references public.profiles (id) on delete cascade,
  name             text not null,                          -- FR-PET-02
  species          text not null check (species in ('dog', 'cat')),  -- FR-PET-02/11
  breed            text,                                   -- FR-PET-04: predefined, Other/custom, or unknown
  birth_date       date,                                   -- FR-PET-05
  birth_is_estimate boolean not null default false,        -- FR-PET-05
  gender           text not null default 'unknown'
                   check (gender in ('male', 'female', 'unknown')),  -- FR-PET-06
  notes            text,                                   -- FR-PET-03
  photo_path       text,                                   -- FR-FILE-06: path in 'pet-photos' bucket
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index pets_owner_idx on public.pets (owner_id);
create trigger pets_touch before update on public.pets
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------------
-- care activities + occurrences (FR-SCH-01..14)
-- ---------------------------------------------------------------------------
create table public.care_activities (
  id               uuid primary key default gen_random_uuid(),
  owner_id         uuid not null references public.profiles (id) on delete cascade,
  pet_id           uuid not null references public.pets (id) on delete cascade,
  type             text not null check (type in
                   ('feeding', 'grooming_bathing', 'medication', 'exercise_walking',
                    'general_care', 'custom')),            -- FR-SCH-01; custom per FR-SCH-02
  custom_type      text,
  title            text not null,
  medication_name  text,                                   -- FR-SCH-09
  notes            text,                                   -- FR-SCH-08/09 optional short notes
  recurrence       text not null default 'none'
                   check (recurrence in ('none', 'daily', 'weekly', 'monthly')),  -- FR-SCH-04
  starts_at        timestamptz not null,
  reminder_minutes integer not null default 0
                   check (reminder_minutes in (0, 10, 30)), -- FR-SCH-14
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index care_activities_pet_idx on public.care_activities (pet_id);
create trigger care_activities_touch before update on public.care_activities
  for each row execute function public.touch_updated_at();

-- Occurrence materialisation (SRS §12 open item): rows are generated for visible
-- windows by the client/repository; per-occurrence status lives here (FR-SCH-06).
-- Edit/delete scopes (FR-SCH-12/13) operate by due_at ranges.
create table public.care_occurrences (
  id          uuid primary key default gen_random_uuid(),
  activity_id uuid not null references public.care_activities (id) on delete cascade,
  owner_id    uuid not null references public.profiles (id) on delete cascade,
  pet_id      uuid not null references public.pets (id) on delete cascade,
  due_at      timestamptz not null,
  status      text not null default 'pending'
              check (status in ('pending', 'completed', 'missed', 'skipped')),
  created_at  timestamptz not null default now(),
  unique (activity_id, due_at)
);
create index care_occurrences_pet_due_idx
  on public.care_occurrences (pet_id, due_at desc);
create index care_occurrences_activity_idx
  on public.care_occurrences (activity_id);

-- ---------------------------------------------------------------------------
-- appointment & vaccination records (FR-REC-01..11)
-- FR-REC-11: no contact number/extra notes on either form.
-- ---------------------------------------------------------------------------
create table public.appointments (
  id               uuid primary key default gen_random_uuid(),
  owner_id         uuid not null references public.profiles (id) on delete cascade,
  pet_id           uuid not null references public.pets (id) on delete cascade,
  clinic_name      text not null,                          -- FR-REC-02
  appointment_date date not null,
  appointment_time time,
  purpose          text,
  status           text not null default 'upcoming'
                   check (status in
                   ('upcoming', 'confirmed', 'completed', 'cancelled', 'missed')),  -- FR-REC-03
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index appointments_pet_date_idx
  on public.appointments (pet_id, appointment_date desc);
create trigger appointments_touch before update on public.appointments
  for each row execute function public.touch_updated_at();

create table public.vaccination_records (
  id                    uuid primary key default gen_random_uuid(),
  owner_id              uuid not null references public.profiles (id) on delete cascade,
  pet_id                uuid not null references public.pets (id) on delete cascade,
  vaccine_name          text not null,                     -- FR-REC-07
  vaccination_date      date not null,
  next_vaccination_date date,                              -- FR-REC-07; reminder hooks FR-REC-09/10
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);
create index vaccination_records_pet_idx
  on public.vaccination_records (pet_id, vaccination_date desc);
create trigger vaccination_records_touch before update on public.vaccination_records
  for each row execute function public.touch_updated_at();

-- Record attachments, images/documents on records (FR-FILE-08).
-- Polymorphic parent (appointment or vaccination); owner-scoped for RLS.
create table public.record_attachments (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null references public.profiles (id) on delete cascade,
  record_type text not null check (record_type in ('appointment', 'vaccination')),
  record_id   uuid not null,
  file_path   text not null,
  file_name   text not null,
  mime_type   text not null,
  size_bytes  integer not null check (size_bytes > 0),
  created_at  timestamptz not null default now()
);
create index record_attachments_owner_idx on public.record_attachments (owner_id);

-- ---------------------------------------------------------------------------
-- explore directory (FR-EXP-01; admin-maintained per FR-EXP-17/FR-ADM-09..14)
-- ---------------------------------------------------------------------------
create table public.service_categories (
  id         bigint generated always as identity primary key,
  name       text not null unique,
  sort_order integer not null default 0,
  is_active  boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.locations (
  id        bigint generated always as identity primary key,
  town      text not null unique,
  state     text not null default 'Sarawak',
  latitude  double precision,
  longitude double precision,
  is_active boolean not null default true
);

create table public.pet_services (
  id            uuid primary key default gen_random_uuid(),
  category_id   bigint not null references public.service_categories (id),
  location_id   bigint not null references public.locations (id),
  name          text not null,
  address       text not null,
  phone         text,
  whatsapp      text,
  hours         text,
  description   text,
  website_url   text,
  social_url    text,
  latitude      double precision,
  longitude     double precision,
  is_recommended boolean not null default false,           -- FR-EXP-08 admin-recommended sort
  is_active     boolean not null default true,             -- FR-ADM-09 inactive hidden from Explore
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index pet_services_category_idx on public.pet_services (category_id);
create index pet_services_location_idx on public.pet_services (location_id);
create trigger pet_services_touch before update on public.pet_services
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------------
-- notification history (FR-NOT-04/05; FR-ADM-18/19 — retention enforced by app)
-- ---------------------------------------------------------------------------
create table public.mobile_notification_history (
  id           uuid primary key default gen_random_uuid(),
  owner_id     uuid not null references public.profiles (id) on delete cascade,
  title        text not null,
  message      text not null,
  related_type text check (related_type in
               ('care_occurrence', 'appointment', 'vaccination')),
  related_id   uuid,
  created_at   timestamptz not null default now()
);
create index mobile_notification_history_owner_idx
  on public.mobile_notification_history (owner_id, created_at desc);

create table public.admin_notifications (
  id          uuid primary key default gen_random_uuid(),
  title       text not null,
  description text,
  created_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Helper (after tables: is_admin() references public.profiles, which Postgres
-- validates at function-creation time)
-- ---------------------------------------------------------------------------

-- Security-definer admin check; avoids RLS recursion on profiles (NFR-SEC-02).
create or replace function public.is_admin()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- ---------------------------------------------------------------------------
-- Row Level Security (NFR-SEC-01/02: owner-only data, admin by policy not UI)
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.pets enable row level security;
alter table public.care_activities enable row level security;
alter table public.care_occurrences enable row level security;
alter table public.appointments enable row level security;
alter table public.vaccination_records enable row level security;
alter table public.record_attachments enable row level security;
alter table public.service_categories enable row level security;
alter table public.locations enable row level security;
alter table public.pet_services enable row level security;
alter table public.mobile_notification_history enable row level security;
alter table public.admin_notifications enable row level security;

-- profiles: a user manages only their own row; role cannot self-escalate (FR-AUTH-10).
create policy profiles_select on public.profiles for select
  using (id = auth.uid() or public.is_admin());
create policy profiles_insert on public.profiles for insert
  with check (id = auth.uid());
create policy profiles_update on public.profiles for update
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() and (role <> 'admin' or public.is_admin()));
create policy profiles_admin_manage on public.profiles for update
  using (public.is_admin());

-- owner-scoped tables: full CRUD for the owner only (NFR-SEC-01).
create policy pets_owner on public.pets for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy care_activities_owner on public.care_activities for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy care_occurrences_owner on public.care_occurrences for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy appointments_owner on public.appointments for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy vaccination_records_owner on public.vaccination_records for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy record_attachments_owner on public.record_attachments for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy notification_history_owner on public.mobile_notification_history for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- directory: readable by any authenticated user, active rows only (FR-ADM-09);
-- writable only by admins (FR-ADM-09/12/13).
create policy categories_select on public.service_categories for select
  using (auth.uid() is not null and is_active = true);
create policy categories_admin on public.service_categories for all
  using (public.is_admin()) with check (public.is_admin());
create policy locations_select on public.locations for select
  using (auth.uid() is not null and is_active = true);
create policy locations_admin on public.locations for all
  using (public.is_admin()) with check (public.is_admin());
create policy pet_services_select on public.pet_services for select
  using (auth.uid() is not null and is_active = true);
create policy pet_services_admin on public.pet_services for all
  using (public.is_admin()) with check (public.is_admin());

-- admin notifications: admins only (FR-ADM-18/19).
create policy admin_notifications_admin on public.admin_notifications for all
  using (public.is_admin()) with check (public.is_admin());

-- ---------------------------------------------------------------------------
-- Storage: pet profile photos bucket (FR-FILE-06; NFR-SEC-04)
-- Path convention: <owner_uuid>/<pet_uuid>/<filename>
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('pet-photos', 'pet-photos', false)
on conflict (id) do nothing;

create policy pet_photos_select on storage.objects for select
  using (bucket_id = 'pet-photos'
         and auth.uid()::text = split_part(name, '/', 1));
create policy pet_photos_insert on storage.objects for insert
  with check (bucket_id = 'pet-photos'
              and auth.uid()::text = split_part(name, '/', 1));
create policy pet_photos_update on storage.objects for update
  using (bucket_id = 'pet-photos'
         and auth.uid()::text = split_part(name, '/', 1))
  with check (bucket_id = 'pet-photos'
              and auth.uid()::text = split_part(name, '/', 1));
create policy pet_photos_delete on storage.objects for delete
  using (bucket_id = 'pet-photos'
         and auth.uid()::text = split_part(name, '/', 1));

-- ---------------------------------------------------------------------------
-- Auth hook: create profile on signup; pet-themed nickname if blank (FR-AUTH-06)
-- ---------------------------------------------------------------------------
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
  insert into public.profiles (id, display_name, photo_url)
  values (new.id, base_name, new.raw_user_meta_data ->> 'avatar_url');
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
