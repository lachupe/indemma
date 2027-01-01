---
id: "FIX.937"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "P1 Bug Triage"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "90ee6dc4-b7eb-49ef-ac97-6f02dc780513", "98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "P1 Bug Triage", "Tickets Verification", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/937-pandora-place-0101@2898f7ad4d"
worktree: "mume3d-fix937-f3"
stage_note: "F3 slice handed to Coordinator (no bake, review LAND, 35/36 py modules pass; only pre-existing 101801 old_kit reds on main)"
assignment: {"session": "90ee6dc4-b7eb-49ef-ac97-6f02dc780513", "name": "P1 Bug Triage", "machine": "archalpha", "worktree": "mume3d-fix937-f3", "branch": "fix/937-pandora-place-0101@2898f7ad4d", "started": "2027-01-01T22:10:52Z"}
---

# FIX.937 — FIX.915 follow-ups: the map hash still compared (F3), the forbid's hole (F4), adopt-by-match on the editor path (F5), mume: keys built by hand and bare map ids (F6), the lineage stop in release and land (F7)
Area: the map hash and room keys after FIX.915 (Fable's keys915 review, storage `coordinator/FABLE-REVIEW-keys915-1205.md` F3-F7)
Depends on: FIX.915 (landed 85dc3bf31)
Owner: unassigned
Branch / worktree: text/followups-915 (this record only)

## Goal and scope

The user, 2026-12-05 (verbatim): "We should never reference the map hash" and "no old ways should stay". After FIX.915 these remain (Fable's review, each with file:line there):
- F3: the map hash is still COMPARED and stops or changes the bake: bake/readings.py:58, bake/knowledge.py:206/208/315, tools/preflight.py:48-49/117, tools/terrain_facts.py:1158, tools/pandora_place.py:1959, tools/relief_read.py:2932/2978, space_rules_load.gd:130 (the rules' cache key), sync_map.gd, finds.py:196, store_check.py. One moved room still stops the bake until terrain_facts and pandora_match are made again.
- F4: the forbid's hole: tools/map_rekey.py:154,157 hashes both exports and escapes MAP_HASH_IN_CODE.
- F5: adopt-by-match and recompute-all are still reachable from the editor's live area, use_found=false and perf_probe (space_rules_load.gd derive()/adopt_found_ids()); profile_knowledge.gd matches rooms by fingerprint at runtime. Tie to the user's space-id rule ("Name should be ID and never searched or matched in any other waz but exact ID match").
- F6: `mume:` keys built by hand in ~28 places (several look up `mume:` only, so a hand line on an `mm:` room never reaches them); bare MMapper ids as a third key form in hand layers (sea_sides_hand 32, land_hand 3, heights_hand, play_zones_hand, tree_trial 120, survey_curated 1).
- F7: only preflight stops a bake on another lineage; release.sh, land.sh --bake and world_bake.py do not.
Slices, each landing alone with its test: F6 (one maker for every key, the bare ids rekeyed) first; F3 with FIX.936 (inputs by facts, not by the map's hash); F5 with the space-id ADR; F4 and F7 small.

## Acceptance

- No code compares or stores the map file's hash (the ratchet list in tests/test_room_key_stable.py at 0).
- One key maker for `mume:` and `mm:`; no bare map id as a room key in a hand layer.
- Every bake path checks the lineage.

## Validation

The named tests; tools/quick_gate.sh; for F3/FIX.936, a bake of a map with one room moved that needs no other tool run first.

Named checks: tests/test_room_key_stable.py asserts that no code compares or stores the map file's hash (its ratchet list at 0), and that one key maker builds every mume: and mm: key.

## Decisions and evidence

- 2026-12-05, coordinator: filed after the keys915 landing (Bake reshaping).

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: F6 first: route the ~28 hand-built mume: keys through MapCatalogue.stable_key()/bake.keys, rekey the bare ids
Blockers / unverified: none

### Slice F4+F7

- F4 records the last applied room-key transition in `data/world/rekey_state.json`. Equivalent exports leave a
  completed transition alone, including swaps. A state record without a transition requires the operator to check
  which keys the files use before explicitly applying the rewrite. The map-hash forbid catches the old export calls
  even when the argument names only the old or new export.
- F7 uses `bake/keys.py:require_map_lineage` for preflight, release, `land.sh --bake` and direct world bake invocations.
  The existing anchor policy still permits maps with too few anchors to judge. The shell checks run before baking,
  and the world entry checks before compiling land or refreshing the manifest.
- Python unittest passed 105 tests in `test_map_rekey`, `test_room_key_stable`, `test_room_keys`, `test_preflight`,
  `test_landing` and `test_tools_conventions`. The lineage tests use temporary maps and stubbed bake boundaries.
  `python3 tools/task_index.py check` passed.
- Changes are in `fix/937-f4-f7`. The worktree Git index is read-only, so the changes are uncommitted. A real bake,
  landing and the full gate remain unverified.

### Slice F6a (2026-12-16, fix/937-f6-1216)

- Taken over from session roomkeys-f6-dec15 (origin/fix/937-f6-port-dec15 @ a8411c18c3, no answer on the board within the
  hour; coordinator, board 11d223376541). Re-applied on main d7a6d04de5 as a bake-input branch for the next package.
- Python: `bake/shared/keys.py` is the one maker and binder of room keys (`room_key`, `server_id_of`, `room_index`,
  `resolver`, `map_resolver`, `is_room_key`); the copies of `SERVER_PREFIX`/`LINEAGE_PREFIX` and the hand-built `mume:`
  keys in bake/ and tools/ call it. `tests/test_room_key_makers.py` forbids a key built anywhere else in bake/ and tools/;
  it and `tests/test_hand_room_key_readers.py` are guards of the room.key fact.
- Data: sea_sides_hand (32), land_hand open_water_sides (3), play_zones_hand (1) and survey_curated (1) rebound from bare
  MMapper ids to portable keys; each of the 37 resolves on the current seed to the room the bare id named. The hand layer
  reader refuses a bare key in these tables.
- Left for slice F6b: the 443 heights_hand statements (bare ids) with the height editor (`tools/edit/ops_heights.gd`), the
  Python and GDScript storey readers and the bake's statement readers (land, planes, side facts, receipts); tree_trial.json
  room lists and per-wood mood keys (`src/shared/rooms/nature_kit.gd`); the GDScript key-maker audit (about 45
  `"mume:" +`/`SERVER_PREFIX +` sites, among them zone_scout.gd, exit_database.gd, zone_models.gd, room_mobs.gd,
  overlay_io.gd, room_key.gd), then a Python forbid for the GDScript side; the 7-row
  `readings/land-canyons-2026-11-11/CALIBRATION.jsonl` in indemma-knowledge names MMapper ids as `mume:<n>` and now reads
  "not in the map" in `tools/readings_land.py check --calibration` until it is rekeyed to `mm:<n>`.

## Branch review 2026-12-16

Branch origin/fix/937-f6-port-dec15 (reviewed 2026-12-16): active work (stage fixing, session roomkeys-f6-dec15, started 2026-12-15T20:27Z; 22 Python modules passed, no gate, Godot or bake): F6 room keys, bake/shared/keys.py owns Python room-key construction and lineage-aware binding, sea, land open water, play-zone and survey tables reject bare keys (37 keys rebound), guard tests/test_room_key_makers.py; original tip kept on backup/fix-937-f6-1faebb5819; left: the 443 height statements with the height editor and storey readers, tree trial room lists and per-wood mood keys, the GDScript key-maker audit, the full gate; changes bake inputs so it needs a bake batch.

### Slice F3a (2026-12-17, fix/937-land-map-hash-1217)

- The land knowledge carries and compares no map hash. Step 1t (bake/facts/terrain_facts.py) stamps no `map.sha1` on its output
  and no `rev` ("map sha1:...") on each fact (FIELDS, fact() and the readers' signatures lose it; step 2's facts lose their empty
  `rev` too); its step row records `schema N`, not the map's sha1; the "facts of another map: run --all" stop is gone (validate()
  already refuses a kept fact naming a room the map has not). step_pieces.terrain_facts() returns no `map`.
- bake/land/knowledge.py: load_layer() no longer refuses terrain facts by the map file's sha1; an applied area whose generated
  facts name a room this map has not stops the bake (facts, not file bytes); load_relief() no longer compares the reading's
  `inputs.map.sha1` (relief_problem() already refuses a reading naming a room this map has not).
- Step 1r: bake/land/relief.py restamp() is put_reading(): it checks and stores the reading, stamping nothing; tools/relief_read.py
  writes the map's file name only into a new reading's `inputs.map`.
- tests/test_room_key_stable.py KNOWN_MAP_HASH_CODE: knowledge.py and terrain_facts.py out (20 -> 18). Rule tests: a facts file is
  read whatever export it was made from (test_terrain_facts, test_knowledge_layer), facts naming a room the map has not stop the
  bake, a relief reading with another map's stamp is taken when its rooms still stand where it read them (test_world_bake).
- Needs a bake (steps 1t, 1r, 2 and 5's knowledge are code of the bake; the terrain_fact and fact pieces lose `rev`).
- Left for F3: bake/readings.py, tools/preflight.py, tools/pandora_place.py, relief_read's own input sums, space_rules_load.gd,
  sync_map.gd, finds.py, store_check.py and the rest of KNOWN_MAP_HASH_CODE.
- Review rework (2026-12-17, review-937.md): knowledge.relief_problem() now checks each room the reading read (its area's rooms
  and its ring) against this map: its `at` must be the room's cell (the bake's placed cell or MMapper's own), its `name` and
  (area rooms) `terrain` the room's; a mismatch refuses the reading in step 1r, preflight and the bake. load_relief() takes the
  map's rooms for it. put_reading() stores `inputs.map` as the file name only (the committed data/world/relief.json keeps its
  old `sha1` until the next tools/relief_read.py run: the tool rewrites it only by reading again, and nothing reads it).
  transform_facts.unstamped() is gone. Rule tests: a moved, renamed or re-terrained room refuses the reading (test_world_bake,
  test_relief_read, test_preflight); the store drops the map digest (test_relief_read).
  Re-review: a reading made with relief_read --spaces wrote the client's cells as `at`, which the bake took and step 1r and
  preflight refused. Now relief_read.stand_as_the_client() keeps MMapper's cell and the reading writes it beside `at` as
  `mmapper` (knowledge.map_cell_of()); knowledge.read_here() compares MMapper's cell only (map_cell()), for 1r, preflight and
  the bake alike. Tests: test_relief_read (a --spaces reading passes all three; a moved one is refused by all three),
  test_preflight (on the real map). The committed reading has no --spaces rooms, so it is unchanged.
- Left for F3 too: the map compares by `file_digest`, which MAP_HASH_IN_CODE does not match. Widening it
  (`file_digest\s*\([^)]*map`) would add 6 files over the ceiling of 18, so the pattern is left for F3:
  bake/land/relief.py:63 (the map against the ingest receipt), bake/inputs/ingest.py:151 (the receipt itself),
  bake/edge_land/transform_edge_land.py:64, tools/relief_read.py:2946 (its heightmap cache), tools/proofreading_rules.py:605,
  tools/cave_shell_identity.py:197. Also through other names: bake/shared/common.py sha1_of/sha256_of, bake/shared/keys.py:34,
  tools/store_check.py:345 and :1690.

## Slice F3b/F6b 2026-12-24

Branch fix/937-room-keys-1224 @ 4840719e13 (pushed, not landed, not gated). Done: ten files left KNOWN_MAP_HASH_CODE (17 to 7): masonry.py, sky.py (dead source_hash parameter), room_reading.py, room_scout.py, relief_reading_sides.py, special_places.py, zone_models.gd, room_mobs.gd, map_report.gd, geo_tool.gd (write-only stamps; zone_models smoke now checks the provenance 'map' name). GDScript mume: keys are built only by RoomKey.server/memory, with a new test in tests/test_room_key_makers.py. Unrun: every test, Godot parse/import, gate, bake; regex checks done by a read-only scan only. Committed data and docs/special-places.md keep the old hash fields until regenerated (not checked whether a drift check compares them). Left, F3: pandora_match.py/pandora_place.py (match map.sha1 is a live guard, needs a fact-based replacement); mapedit_request.gd map.sha256 (contract with mapedit_inbox, finds.py compare, finds_share, mapedit smoke); sync_map.gd, map_catalogue.gd, space_rules_load.gd (runtime cache keys); world_bake.py world.json stamps read by store_check.py; the file_digest compares (land/relief.py, ingest.py, transform_edge_land.py, relief_read.py heightmap cache, proofreading_rules.py, cave_shell_identity.py). Left, F6b: heights_hand bare ids (443 statements, ops_heights.gd, storey and bake readers); tree_trial.json room lists and nature_kit.gd mood keys; MapSeed's own SERVER_PREFIX copy (reads only); mm: keys via MapCatalogue.lineage_key are not covered by the GDScript forbid; readings/land-canyons CALIBRATION.jsonl in indemma-knowledge.

## Independent review 2026-12-25 · 87139ad81f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 87139ad81f
- verdict: land
- check: test_room_key_stable.py
- remaining: slices F3, F4, F5 and the rest of F6b
- source: storage/topics/bugfixing-1224b/review-independent-937.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-31

By reading on integration/bake-1231: F4, F6a, F7, F3a cured. Open: F3 = tools/pandora_place.py compares the map sha1 (place-reading runs only); F5 = derive()/adopt_found_ids() reachable, profile_knowledge matches by room fingerprint (needs a decision); F6b = heights_hand.json names rooms by bare ids (needs a bake). Detail: storage/topics/bugfixing-1230/d8-findings.md section 4.
