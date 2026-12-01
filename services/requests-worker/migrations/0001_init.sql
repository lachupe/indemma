-- FEAT.125 stage 2: players' map requests and finds, gathered in one D1 database.
-- Apply with `wrangler d1 migrations apply mume3d-finds` (--local for wrangler dev).

CREATE TABLE installs (
  install_id     TEXT PRIMARY KEY,            -- 32 hex, made by the Worker at registration
  created_at     TEXT NOT NULL,
  client_version TEXT NOT NULL DEFAULT '',
  blocked        INTEGER NOT NULL DEFAULT 0   -- 1: every upload refused (POST /v1/admin/block)
);

CREATE TABLE records (
  seq            INTEGER PRIMARY KEY AUTOINCREMENT,  -- export cursor
  id             TEXT NOT NULL UNIQUE,               -- the client's record id (a request's request_id); a retry is a no-op
  install_id     TEXT NOT NULL REFERENCES installs(install_id),
  kind           TEXT NOT NULL,
  content_hash   TEXT NOT NULL,                      -- sha256 of kind + payload: the same text under a new id is a duplicate
  created_at     TEXT NOT NULL,                      -- the client's clock
  received_at    TEXT NOT NULL,                      -- the Worker's clock; rate limits count by it
  character      TEXT NOT NULL DEFAULT '',
  client_version TEXT NOT NULL DEFAULT '',
  map_sha256     TEXT NOT NULL DEFAULT '',
  world_key      TEXT NOT NULL DEFAULT '',
  payload        TEXT NOT NULL,                      -- JSON
  UNIQUE (install_id, content_hash)
);
CREATE INDEX records_install_time ON records (install_id, received_at);

-- Registrations per day and address, for the registration limit. The address is kept only as a salted hash that
-- changes daily; rows older than two days are deleted on the next registration.
CREATE TABLE registrations (
  ip_hash TEXT NOT NULL,
  day     TEXT NOT NULL,
  count   INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (ip_hash, day)
);
