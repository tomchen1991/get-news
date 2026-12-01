-- The live feed needs only completed hourly search attempts, in display order.
CREATE INDEX site_completed_hourly ON site_attempts(started_at DESC,id)
 WHERE kind='search' AND status='completed' AND id LIKE 'hourly:%';
-- Rotation consults only the chosen topic's configured query hashes.
CREATE INDEX site_search_ref_latest ON site_attempts(ref,started_at DESC) WHERE kind='search';
