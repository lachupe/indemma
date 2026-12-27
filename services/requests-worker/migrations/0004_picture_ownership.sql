ALTER TABLE records ADD COLUMN picture_key TEXT;
UPDATE records SET picture_key = 'pictures/' || id || '.webp' WHERE picture > 0;

CREATE TABLE picture_cleanup (
  key TEXT PRIMARY KEY,
  due INTEGER NOT NULL
);
CREATE INDEX picture_cleanup_due ON picture_cleanup (due);

CREATE TRIGGER attached_picture AFTER UPDATE OF picture_key ON records
WHEN NEW.picture_key IS NOT NULL AND OLD.picture_key IS NULL
BEGIN
  DELETE FROM picture_cleanup WHERE key = NEW.picture_key;
  INSERT INTO registrations (ip_hash, day, count) VALUES ('pictures', date('now'), 1)
    ON CONFLICT (ip_hash, day) DO UPDATE SET count = count + 1;
END;

CREATE TRIGGER removed_picture AFTER DELETE ON records
WHEN OLD.picture_key IS NOT NULL
BEGIN
  INSERT OR IGNORE INTO picture_cleanup (key, due) VALUES (OLD.picture_key, 0);
END;

CREATE TRIGGER taken_record AFTER DELETE ON records
WHEN OLD.kind = 'update'
BEGIN
  INSERT OR IGNORE INTO taken_updates (id, taken_at) VALUES (OLD.id, strftime('%Y-%m-%dT%H:%M:%fZ', 'now'));
END;
