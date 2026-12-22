---
id: "FIX.208"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.208"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.208 — python_unittests red on main: the Rivendell place reading lacks Crazy Wizard's Hut after FIX.89's found refresh
## Goal and scope

`python_unittests` (fast tier) red on main aeb743a5f (full run, `/home/aza/mume/storage/final-aeb743a5f/fast/python_unittests.log`):
`tests/test_place_reading.py` `test_the_stored_readings_hold` on `rivendell-10085070`: "rooms: one row for every
room, in the bundle's order; missing fp:bd0444085097" and "openings: Steep Path through the Vineyards south leads to
no room outside".

Owned path: `data/world/readings/places/rivendell-10085070.json`.

## Acceptance

- The whole Python suite passes on `/home/aza/mume/adra.xml`, every check kept; readings_places_smoke green.

## Validation

`python3 -m unittest discover -s tests -p 'test_*.py'`: OK (12 skipped), was 1 failure.
`tools/place_reading.py restamp --list`: 0 restamped, 0 fail, 543 as they were. readings_places_smoke: ok (22 checks).

## Decisions and evidence

Cause: FIX.89 (night/ground) roofed Crazy Wizard's Hut (104099, fp:bd0444085097) by hand; found.json's refresh
after it (41172d981) dropped the hut's own cave space, so the hut joined Rivendell's patch (`patch:mume:10085070`).
The Rivendell reading (2026-10-08) still named the hut as an opening south of Steep Path through the Vineyards and
had no row for it. Same pattern as FIX.198.

Change (hand-assembled from stored rows, no new reading):
- one row for the hut inserted in the bundle's order (after A Small House, fp:ae5bd270e626), taken from its stored
  single-room reading (`data/world/readings/rivendell.jsonl.gz`, rr-6, 2026-10-03): `indoors`, `built`, basis
  `stated`, quote "This little hut is made"; level -1, the level of Steep Path through the Vineyards it opens from
  (the single reading: level with the room north; the reading's own rule: player houses reached through doors are
  levelled with their path). No stored cave place reading existed for the hut.
- the opening Steep Path through the Vineyards south (to the hut) taken out: that door is now inside the place, and
  the hut has no other exit. A compass door on one level takes no way row in this reading.
- a doubt saying what was edited and why.
- stored with `tools/place_reading.py store` (reader and date kept), so `bundle_hash` is restamped (8ec32ee14f60 ->
  fef736144c38).
- `python3 tools/readings_places.py` regenerated: no change (Rivendell has no accepted look lines), so
  `readings_places.json` and `readings_places_over.json` stay as they are.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/final-three (the commit named "FIX.208")
Implemented: Rivendell's reading follows the FIX.89 found refresh (one row added, one opening out, restamped).
Validation: Python suite OK; readings_places_smoke ok.
Next action: none
Blockers / unverified: the row is hand work from the stored single-room reading, not re-read; nothing drawn changes.
Proposed TODO / changelog text: "python_unittests green again (FIX.208): the Rivendell place reading follows
found.json's refresh after FIX.89, which moved Crazy Wizard's Hut (104099) into Rivendell's patch: its row from its
stored single-room reading, the path's opening to it taken out, restamped. Nothing drawn changes."
