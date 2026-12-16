-- Allow 'other' species so the Add/Edit Pet forms' third option can be
-- saved (FR-PET-11: predefined dog/cat plus custom 'other'). Values are
-- stored lowercase; the app maps display case at the model boundary.

alter table public.pets drop constraint if exists pets_species_check;

alter table public.pets
  add constraint pets_species_check
  check (species in ('dog', 'cat', 'other'));
