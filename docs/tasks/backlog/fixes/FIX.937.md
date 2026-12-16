---
id: "FIX.937"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Branch review 2026-12-16

Branch origin/fix/937-f6-port-dec15 (reviewed 2026-12-16): active work (stage fixing, session roomkeys-f6-dec15, started 2026-12-15T20:27Z; 22 Python modules passed, no gate, Godot or bake): F6 room keys, bake/shared/keys.py owns Python room-key construction and lineage-aware binding, sea, land open water, play-zone and survey tables reject bare keys (37 keys rebound), guard tests/test_room_key_makers.py; original tip kept on backup/fix-937-f6-1faebb5819; left: the 443 height statements with the height editor and storey readers, tree trial room lists and per-wood mood keys, the GDScript key-maker audit, the full gate; changes bake inputs so it needs a bake batch.
