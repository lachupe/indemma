-- FEAT.417: the ids of the `update` records the project has taken (exported and then marked done). An update's id is its
-- content's (the store, the key and the entry without its day stamps), so another install sending what was already taken
-- is a duplicate, never stored again (the user, 2026-11-29: "the cloudflare should actually not receive update, that was
-- already pushed by someone"). Only ids are kept: no payload, no install.
-- Apply with `wrangler d1 migrations apply mume3d-finds --remote`.

CREATE TABLE taken_updates (
  id        TEXT PRIMARY KEY,
  taken_at  TEXT NOT NULL
);
