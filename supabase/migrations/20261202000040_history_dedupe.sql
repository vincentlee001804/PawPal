-- PR F: notification history dedupe + trim support (FR-NOT-04).
-- History rows are written by an app-open sync pass (occurrences whose
-- alert time has passed); the unique constraint makes the sync idempotent,
-- and the retention job removes entries older than 30 days.

alter table public.mobile_notification_history
  add constraint mobile_notification_history_dedupe
  unique (owner_id, related_type, related_id);
