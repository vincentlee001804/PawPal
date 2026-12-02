-- PR D: occurrence scope support for recurring care activities.
-- Traceability: FR-SCH-05 (no automatic end), FR-SCH-12/13 (edit/delete
-- scopes: this occurrence / this and future / all).

-- Recurrence stop (inclusive). Set when a "this and future" split trims an
-- activity; NULL means the recurrence continues until manually deleted
-- (FR-SCH-05).
alter table public.care_activities
  add column ends_at timestamptz;

-- Tombstone for "delete this occurrence only" on recurring activities:
-- the row stays so materialisation does not recreate it, but reads filter
-- is_excluded rows out (FR-SCH-13).
alter table public.care_occurrences
  add column is_excluded boolean not null default false;

comment on column public.care_activities.ends_at is
  'Recurrence end, inclusive. Set by this-and-future splits; NULL = no automatic end (FR-SCH-05).';
comment on column public.care_occurrences.is_excluded is
  'Tombstone for deleting a single occurrence of a recurring activity (FR-SCH-13, this-occurrence-only).';
