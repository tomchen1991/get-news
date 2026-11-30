-- Start at rollout: don't replay historical decisions. A monotonic sequence also
-- distinguishes judgments completed at the same millisecond or after a delay.
CREATE TABLE site_push_judgments (
  seq INTEGER PRIMARY KEY,
  article_id TEXT NOT NULL,
  topic_id TEXT NOT NULL
);
CREATE TRIGGER site_push_judgment_insert AFTER INSERT ON site_candidates
WHEN NEW.status='accepted' BEGIN
  INSERT INTO site_push_judgments(article_id,topic_id) VALUES(NEW.article_id,NEW.topic_id);
END;
CREATE TRIGGER site_push_judgment_update AFTER UPDATE OF status ON site_candidates
WHEN NEW.status='accepted' AND OLD.status!='accepted' BEGIN
  INSERT INTO site_push_judgments(article_id,topic_id) VALUES(NEW.article_id,NEW.topic_id);
END;
CREATE TABLE site_push_capture_cursor (activation INTEGER PRIMARY KEY, seq INTEGER NOT NULL);
