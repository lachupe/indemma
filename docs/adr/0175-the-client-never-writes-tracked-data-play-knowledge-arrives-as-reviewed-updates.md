# 0175 — The client never writes tracked data; play knowledge arrives as reviewed updates
Status: accepted
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: data, architecture, protocol   Tickets: FEAT.417

## The user's words
> push UI to implement a ticket to implement sending updates for all of this over the cloudflare worker. But only
> updates. And implement a skill pulling the update and pushing them to latest version after a review. Review may be
> something like acceptance tool.

(As the coordinator relayed them, 2026-11-29. "All of this": what the playing client had written into the tracked
data/items/items.json, data/mobs/mobs.json and data/world/exits.json of the user's checkout, which held it 456 commits
behind main.)

## Context
The play stores (ItemDatabase and ExitDatabase on JsonStore, MobDatabase) wrote the shipped files themselves, through
DataRoot, so that what one player's client learned reached the repo by being committed from that checkout. Every
session rewrote megabyte files, the checkout could not follow main, and nothing reviewed what came in.

## Decision
- No code path of the client writes a tracked file. The shipped items, exits and mobs files are a read-only base.
- What an install learns or changes in play is kept in its own files, user://play/items.json, exits.json, mobs.json:
  only those entries (for mobs only its parts: sources.seen, sources.examined, model), laid over the base on load,
  this install's fields winning.
- Each entry saved there goes, only in the data program (FEAT.281), as one `update` record to the project's Worker
  through the one finds path (FindsShare -> Worker -> tools/finds.py): {store, key, entry, base_version}, with the
  client version and the world key, never a whole file and never a character's name. The record's id is its content's.
  The Worker's never-posted `examine`, `look` and `exit` kinds are gone.
- Updates reach main only through a review: `tools/finds.py updates` shows each against latest main (new, changed,
  already there, conflicting installs; take or drop), `apply-updates --write` deep-merges the taken ones on a branch off
  latest origin/main (a null removes a field), and the branch lands through the Coordinator (skill mume3d-apply-finds).
- The shipped file's `version` (written by the release packer only, never on main; "dev" where none) is kept with the
  install's own entries and each update as `base_version`, an opaque string compared only for equality (agreed with
  the release build). On every load, an own entry the shipped file already holds (day stamps aside) leaves the own file,
  which is rewritten: the user, 2026-11-29, "when new files arrives, the local one has to be edited".
- An update's id is its content's, the day stamps (`at`, `first_seen`) aside, so installs that learned the same send the
  same id; the Worker keeps the ids of the updates it has handed over (ids only) and takes such a record as a duplicate
  (the user, 2026-11-29: "the cloudflare should actually not receive update, that was already pushed by someone").

## Why
A player's machine is not a place data is authored: one reviewed path keeps main the only truth, lets any number of
installs contribute, and keeps a checkout able to follow main. One record kind and one apply rule keep to the user's
"one type or reader per data shape".

## Consequences
- The importer (tools/import_mobs.py) stays the only writer of mobs.json besides a reviewed apply.
- Out of scope here: the meshy tools' data/images/library.json and task_index's TODO.md (tools, not the client); the
  zone scout's untracked records under data/world/readings/scout (a developer tool, read by tools/room_scout.py).
- The Worker change needs its migration and a deploy (`cd services/requests-worker && npx wrangler d1 migrations apply
  mume3d-finds --remote && npx wrangler deploy`), the user's step.
- Kept locally on purpose (the user, asked 2026-11-29): without the own files every session would examine and send again
  what the release still lacks, and a model chosen by hand would reset at each start.

## Sources
src/runtime/session/json_store.gd, mob_database.gd, item_database.gd, exit_database.gd, zone_models.gd;
src/runtime/features/finds_share.gd; services/requests-worker/src/index.js; tools/finds.py, tools/finds_updates.py;
.claude/skills/mume3d-apply-finds/SKILL.md; docs/tasks/backlog/features/FEAT.417.md.
