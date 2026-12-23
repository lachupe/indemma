---
id: "FIX.1089"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "58771924cbce 2026-12-20"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["unbaked_read_smoke"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "58771924cbce 2026-12-20", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1089 --session=NAME)"
implementers: ["fix-1089-unbaked-maps"]
---

# FIX.1089 — Tests read maps that never went through the bake: made-up maps and hand-loaded real maps answer the empty unbaked folder
## Goal and scope

Since the split the game reads only baked rows, and since PERF.83 (34403227ca) a catalogue with no bake folder reads the folder
`INDEMMA_UNBAKED` names (tests/test_support.gd -> `BakedFixture.unbaked_folder()`): one empty rooms row file and nothing else. A
test that builds a map in code (`MapCatalogue.new()`) or loads the real map and the shipped layers by hand (`load_map()` plus
`OverlayMerge.load_files()`) and never goes through `BakedFixture` (`bake_made_up()`) or `BakedMapLoad.open_map()`
(`open_baked_map()`) reads no looks, no grounds, no edges and no ways: every read answers empty, with only a "run the bake"
error line. Its checks then guard a map the game never draws. 77e0216b60 (12-09) moved nine tests to the one path; these
seven were left and went red on main for v0.2.0 (record fc4dbcdaed, map tier): hut_frontage, place_mist, maze_mist,
save_thread, way_object_rows, under_bridge, vertical_entrance. FIX.1088 (variance_smoke) and FIX.1029 (props_smoke) are
the same class.

Owned paths: tests/*_smoke.gd that build or load a map; tests/test_support.gd; tools/lib/baked_fixture.gd.

Fact and owner: none new; the tests read the bake's facts through their owners (BakedRooms, BakedLayout, BakedEdges, WayRecords).

## Acceptance

- Every red test of the seven reads its map through the one fixture path: a made-up map through `bake_made_up()`, the real map
  through `open_baked_map()` (or the explorer's own load).
- Next step (the class at its source): reading the unbaked folder fails a test with one sentence naming the two paths, so a
  new test cannot read a map without its bake. Before that lands, the tests still reading it silently move to the one path
  (main-map gate logs of fc4dbcdaed: arrangement_size, cave_mouths, ceilings, exit_lines, front_stairs, ground_edges, minimap,
  region, room_sky, variance (FIX.1088), and tests in the shared-map runner bundles).

## Validation

The seven by name, alone (tests/run_all.sh --no-cache --no-shared NAME); tools/quick_gate.sh naming them.

Named checks: hut_frontage_smoke, place_mist_smoke, maze_mist_smoke, save_thread_smoke, way_object_rows_smoke, under_bridge_smoke and vertical_entrance_smoke read their map through the one fixture path (bake_made_up or open_baked_map).

## Decisions and evidence

- Findings: <storage>/hunt/release-fixture-1211.md.
- way_object_rows: opened on the baked map, 17 sampled rows have a secret face with no cover. They are secret doors their
  room's words describe (bake/edges/way_sides.py face_of: covered = secret and not described; 1385: "There are doors to the
  east and west"); WayObject.filling() shows a cover only where the row has one. The check follows that rule: a secret shut
  face with a cover shows it, one without shows no cover.
- under_bridge: the made-up half bakes its ways too. Its real red was another cause: the pkg27 release bake made 5012's way
  down a ground way (drawn by GroundWayBuilder through WayBuilder.build); the test built it as a flight (RoomWaysBuilder),
  reach NaN. The flight-head check applies to a drawn flight; a ground way is checked to run down from the deck.
- vertical_entrance: the synthetic half was green. The real-map half asserted that the explorer seats the spaces at load
  (layout.seat_ms > 0): the baked layout is seated by the bake, the game seats nothing. Its 7 "unseated" spaces are all
  entered from an anchor with no exit in the front's direction (one-way: only the way back exists, e.g. damp-ledge
  115161 up, escape-passage-2 7642 down): no way at the anchor to seat over. The check now takes the spaces with both
  ways and asks the baked layout to have seated them.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: branch fix/release-fixture-bake
Implemented: the seven tests read their maps through the one path (bake_made_up / open_baked_map); way_object_rows,
under_bridge and vertical_entrance checks follow the bake's rules (described secret doors, ground ways, both-way spaces).
Validation: each of the seven alone, green (tests/run_all.sh --no-cache --no-shared); the gate record of the branch head.
Next action: the fail-loud guard on the unbaked folder, after the remaining silent readers move (Acceptance)
Blockers / unverified: FIX.1088 (variance) and FIX.1029 (props) not done here: opened baked, variance shows 9 other reds.

## Verification routing 2026-12-15

The seven fixture changes landed in 6b3ed9c50125. The two smoke names in the scope belong to other tickets.
The requested guard remains in Acceptance and the handoff above. Keep this open pending that guard.

## Check 2026-12-17

Verdict: still real (the guard only). The seven fixture changes are on main (6b3ed9c501) and FIX.1088 is done (7372248778). The
fail-loud guard is missing: baked_rooms.gd answers the unbaked folder with push_error, which test_support's ScriptErrors does not
count. About 110 tests/*.gd build maps with no BakedFixture/BakedMapLoad reference (region_smoke and room_sky_smoke among them).
Turning the guard on now would fail an unknown set at once, so this is more than one problem. Next: a survey run with the guard on
(a scratch branch), move the real readers in batches, then land the guard.

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned. The seven fixture changes landed earlier (6b3ed9c501); the fail-loud guard is the part not started.

## Guard survey 2026-12-20

The survey for the guard (run from this session on the laptop) put the user's game into swap: one map-tier shared runner peaked at 8 GB against GODOT_SLOT_GB=4.5. Filed as FIX.1310 (the slot counts Godots, not memory); not a bypass of the slot.

## Refresh 2026-12-22

The guard is built: 58771924cb, 2026-12-20 (reading a map that never went through the bake fails the test). "Not started" of 2026-12-18 and the "Next action" above are older. The change is in tests only. Open: an independent review.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: unbaked_read_smoke
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
