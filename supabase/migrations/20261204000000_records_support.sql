-- #26 PR G: appointment/vaccination reminder settings + attachments storage.
-- Traceability: FR-REC-06/09/10 (reminders), FR-FILE-08 (record attachments,
-- images only in MVP — documents deferred by team decision, 2026-12-04).

-- Vaccination reminder settings (FR-REC-09): user-chosen offset in days
-- (7 / 3 / 1 before, or 0 = on the date) and per-record disable.
alter table public.vaccination_records
  add column reminder_enabled boolean not null default true,
  add column reminder_offset_days integer not null default 7
    check (reminder_offset_days in (0, 1, 3, 7));

comment on column public.vaccination_records.reminder_offset_days is
  'Days before next_vaccination_date the reminder fires; 0 = on the date (FR-REC-09).';

-- Private bucket for record attachments (images), owner-path scoped like
-- pet-photos: <owner_uuid>/<record_type>/<record_uuid>/<filename>.
insert into storage.buckets (id, name, public)
values ('record-attachments', 'record-attachments', false)
on conflict (id) do nothing;

create policy record_attachments_select on storage.objects for select
  using (bucket_id = 'record-attachments'
         and auth.uid()::text = split_part(name, '/', 1));
create policy record_attachments_insert on storage.objects for insert
  with check (bucket_id = 'record-attachments'
              and auth.uid()::text = split_part(name, '/', 1));
create policy record_attachments_update on storage.objects for update
  using (bucket_id = 'record-attachments'
         and auth.uid()::text = split_part(name, '/', 1))
  with check (bucket_id = 'record-attachments'
              and auth.uid()::text = split_part(name, '/', 1));
create policy record_attachments_delete on storage.objects for delete
  using (bucket_id = 'record-attachments'
         and auth.uid()::text = split_part(name, '/', 1));
