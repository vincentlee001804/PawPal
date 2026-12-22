/**
 * Maps raw Supabase/postgREST/network errors to plain sentences an admin can
 * act on. The raw message is always logged for the team (NFR-SEC audit trail);
 * it never reaches the UI unmodified (heuristic 9).
 */
export function friendlyError(e: unknown): string {
  const raw = e instanceof Error ? e.message : String(e);
  console.error('[pawpal-admin]', raw);

  if (/failed to fetch|networkerror|load failed|fetch failed/i.test(raw)) {
    return 'Network error — check your connection and retry.';
  }
  if (/timeout|timed out/i.test(raw)) {
    return 'The request timed out — please retry.';
  }
  if (raw.includes('23503')) {
    return 'That item is still in use and cannot be changed or deleted.';
  }
  if (raw.includes('23505') || /duplicate key/i.test(raw)) {
    return 'A record with that value already exists.';
  }
  if (/invalid input syntax/i.test(raw)) {
    return 'A value was rejected by the database — check the formats and retry.';
  }
  return 'Something went wrong. Please retry; if it persists, note the time and contact the team.';
}
