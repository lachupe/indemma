---
id: "FEAT.417"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FEAT.417 — Play knowledge leaves the client only as reviewed updates: no writes to tracked data
## Goal and scope

The user, 2026-11-29 (through the Coordinator): "implement sending updates for all of this over the cloudflare worker. But
only updates. And implement a skill pulling the update and pushing them to latest version after a review. Review may be
something like acceptance tool." The playing client had written straight into the tracked data/items/items.json,
data/mobs/mobs.json and data/world/exits.json of the user's checkout (kept: storage/user-checkout-drop-1129/
local-play-data.diff), which held the checkout 456 commits behind main.

Writers found in that diff: the client's play stores (JsonStore: ItemDatabase, ExitDatabase; MobDatabase's seen, examined
and model parts) through DataRoot. data/images/library.json is the meshy tools' and TODO.md task_index's: not the client,
out of scope.

1. Client: the shipped files are read-only. Each store keeps only the entries this install learned or changed, in
   user://play/<store>.json, laid over the shipped base on load. No code path of the client writes under res://data or the
   data root.
2. Each changed entry is queued in FindsShare's outbox as one `update` record (only while in the data program, FEAT.281),
   never a whole file.
3. Worker (services/requests-worker/): kind `update` takes the place of the never-posted `examine`, `look`, `exit`.
4. Tools and skill: `tools/finds.py` pulls them (as it pulls everything), writes a review page (per entry: new or changed
   against latest main, take or drop, as tools/accept.py does), and applies the taken ones onto latest main on a branch,
   which goes to the Coordinator as PLEASE LAND. Skill: mume3d-apply-finds, extended (the same finds path; absorbs FEAT.406).
5. An ADR: the client never writes tracked data; play knowledge arrives as reviewed updates.

## The update record (the contract)

    {"id": "<sha1 of store|key|entry JSON, 32 hex>", "kind": "update", "created_at": ISO, "client_version": ..., "world_key": ...,
     "base_version": "<the shipped file's version, or dev>",
     "payload": {"store": "items" | "exits" | "mobs", "key": "<the entry's key in the file's section>",
                 "entry": {... only the parts the client owns ...}}}

- items: the whole entry (items.json `items` section); exits: the room's entry {direction: {...}} (exits.json `exits`);
  mobs: {"sources": {"seen": ..., "examined": ...}, "model": ...}, whichever of the three the client holds.
- The id is the content's: the same entry sent twice is one record; a later change is a new record. The review keeps the
  newest per (store, key, install).
- An update's id is its content's without the day stamps (`at`, `first_seen`): the same knowledge from two installs is one
  id, and the Worker never stores an id it has already handed over.
- Apply = deep merge of `entry` into main's entry at `key` (dictionaries merged, leaves and lists replaced); a null value removes that field
  (a mob's model cleared by hand is {"model": null}; no error if main lacks it); a key main does
  not have is added. Never a whole file.

## Acceptance

- Playing (collector on, examines, a model set by hand) changes no tracked file: `git status` clean after a session.
- The learned entries survive a restart (user://play/) and show over the shipped data.
- In the program, each change goes out as one `update` record; out of it nothing leaves.
- `finds.py` pulls updates, the review page lists each with its diff against latest main, and the taken ones land on a
  branch off latest main; dropped ones are deleted on the Worker with the reason.

## Validation

Godot smokes over the stores (load base + local, save writes only user://, nothing under res://data), FindsShare queueing an
update; python tests over finds.py's review and apply (new, changed, unchanged, conflicting installs, repeat apply);
Worker tests (`npm test` in services/requests-worker). quick_gate. The Worker deploy (wrangler) is the user's step.

## Decisions and evidence

- Agreed with Release build (mume-51), 2026-11-29: each shipped file may carry a top-level `"version"` (beside `about`,
  `schema`), written by the release packer only, never on main; the client reads it with the default `"dev"`. The overlay
  and each update record carry it as `base_version`. An opaque string compared only for equality (the pack manifest
  decides what is newer; planned shape `<pack>-<YYYY.MM.DD>-<n>`, not parsed). A newer base leaves the overlay as it is,
  laid over the new base; the review absorbs it. Optional later: drop an overlay entry a newer base holds unchanged.

- The user's rule "one type or reader per data shape": one record kind for every store, one apply (deep merge), the one
  finds path (FindsShare -> Worker -> finds.py), no second channel.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: feat/play-updates-1129
Implemented: JsonStore (items, exits; zone models with no base) and MobDatabase read the shipped file from res:// (off
DataRoot, agreed with Release build) and write only user://play/<store>.json, the own entries laid over the base on load;
each saved entry is told once (`learned`) and FindsShare queues it as an `update` record in the data program
(explorer_root wires the three stores). MobDatabase's merge-into-the-shipped-file machinery is deleted; both stores write
through JsonStore.write_out(). tools/merge_store.gd keeps only --kind=zones. Worker kind `update` (examine/look/exit gone);
tools/finds.py `updates` (review page on accept.py's shared server) and `apply-updates` (deep merge onto a branch off
latest origin/main; a null removes a field); skill mume3d-apply-finds extended (absorbs FEAT.406); ADR 0175.
Validation: play_updates_smoke (new) and the store smokes (data_root, save_thread, zone_models, mobs, friend_sides,
collector, io_queue, mob_panel, mob_gatherer, weapons, examine_marks, hover_card, spider_comfort, examine_popup, mob_notes,
scripts_compile) green; python tests.test_finds_updates, test_finds_pull, test_accept*; `npm test` in services/requests-worker
16/16 (the tools half's worker); quick_gate on the handed-over head.
Also (the user, 2026-11-29, after "delete the local saving?" was weighed and kept): every load drops the own entries the
shipped file already holds (JsonStore.take_in_own(prune), MobDatabase likewise; the next save removes them from the own
file); an update's id is its content's without day stamps (FindsShare.content_id()); the Worker keeps the ids of updates
marked done (migration 0003 `taken_updates`) and takes a known one as a duplicate; the review treats an update that
differs from main only in day stamps as already in main.
Next action: the user deploys the Worker: `cd services/requests-worker && npx wrangler d1 migrations apply mume3d-finds
--remote && npx wrangler deploy`. Then FEAT.406 closes as
absorbed.
Blockers / unverified: no live play session yet (the review page was not clicked through; apply-updates --write not run end
to end on real records: there are none until the Worker is deployed and a player in the program plays).
