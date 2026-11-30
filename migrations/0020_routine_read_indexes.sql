-- Empty recovery sweeps should not visit completed runs or attempts.
CREATE INDEX site_runs_running ON site_runs(started_at) WHERE status='running';
CREATE INDEX site_attempts_reserved ON site_attempts(started_at) WHERE status='reserved';
CREATE INDEX site_runs_latest ON site_runs(started_at DESC,status);
CREATE INDEX site_runs_last_work ON site_runs(finished_at DESC) WHERE status='completed' AND searches+evaluations>0;
CREATE INDEX site_news_published ON site_news(published_at DESC);
CREATE INDEX site_article_best_topic ON site_candidates(article_id,score DESC,topic_id) WHERE status='accepted';
CREATE INDEX site_push_by_attempt ON site_push_events(attempt_id);

-- Keep the attempt ledger authoritative, including failed/crashed requests and
-- actual credit adjustments. D1 applies the backfill and triggers in one migration.
CREATE TABLE site_budget_days (
 kind TEXT NOT NULL, month TEXT NOT NULL, day TEXT NOT NULL, units INTEGER NOT NULL CHECK(units>=0),
 PRIMARY KEY(kind,month,day)
) WITHOUT ROWID;
INSERT INTO site_budget_days SELECT kind,month,day,SUM(units) FROM site_attempts GROUP BY kind,month,day;
CREATE TRIGGER site_budget_insert AFTER INSERT ON site_attempts BEGIN
 INSERT INTO site_budget_days VALUES(NEW.kind,NEW.month,NEW.day,NEW.units)
 ON CONFLICT(kind,month,day) DO UPDATE SET units=units+NEW.units;
END;
CREATE TRIGGER site_budget_update AFTER UPDATE OF kind,month,day,units ON site_attempts BEGIN
 UPDATE site_budget_days SET units=units-OLD.units WHERE kind=OLD.kind AND month=OLD.month AND day=OLD.day;
 INSERT INTO site_budget_days VALUES(NEW.kind,NEW.month,NEW.day,NEW.units)
 ON CONFLICT(kind,month,day) DO UPDATE SET units=units+NEW.units;
END;
CREATE TRIGGER site_budget_delete AFTER DELETE ON site_attempts BEGIN
 UPDATE site_budget_days SET units=units-OLD.units WHERE kind=OLD.kind AND month=OLD.month AND day=OLD.day;
END;
