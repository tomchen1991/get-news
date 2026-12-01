-- A reservation consumes automatic delivery even if the send crashes or times out.
-- Keep push intents and delivery receipts for audit; index only unreserved intents.
ALTER TABLE site_push_events ADD COLUMN message_reserved INTEGER NOT NULL DEFAULT 0 CHECK(message_reserved IN (0,1));
UPDATE site_push_events SET message_reserved=1 WHERE id IN (SELECT id FROM site_message_deliveries);
CREATE INDEX site_push_message_pending ON site_push_events(created_at,id) WHERE message_reserved=0;

CREATE TRIGGER site_message_mark_reserved AFTER INSERT ON site_message_deliveries BEGIN
 UPDATE site_push_events SET message_reserved=1 WHERE id=NEW.id AND message_reserved=0;
END;
-- Also handle a push intent inserted after an existing reservation (e.g. an import).
CREATE TRIGGER site_push_existing_reservation AFTER INSERT ON site_push_events
WHEN NEW.message_reserved=0 AND EXISTS(SELECT 1 FROM site_message_deliveries WHERE id=NEW.id) BEGIN
 UPDATE site_push_events SET message_reserved=1 WHERE id=NEW.id;
END;
