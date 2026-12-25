---
id: "BAKE.131"
kind: "bake"
status: "done"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.606"]
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.131 — Move the existing props writer into the release recipe
## Goal and scope

`tools/bake_props.gd` dumps word-rule inputs. `tools/props_bake.py` decides the room contents in
`plan()` and writes `data/overlays/props.json.gz`. Migrate that writer into one Python release step
and port the word input calculation. Part of FEAT.586.

## Acceptance

- Register a single tag in `bake/recipe.py`, `bake/folders.json` and `bake/release.sh` before its consumers.
  Declare readings, rules, registry, hand overrides and other inputs. Store the decisions by room. Remove
  the Godot dump, separate layer writer and any dependence on the previous generated layer.
- Remove generated props from ingest and the input lists in `bake/inputs/overlay_defaults.py` and
  `bake/bake_inputs.py`. Feed overlay consumers from pieces and game readers from the final binary.
  Replace the layer digest in `tests/test_props_layer_fresh.py` and the old bake input checks with freshness
  based on the step's reads and pieces. Verify a changed rule, reading or hand edit reaches the affected rooms.
- Retire the stale-layer rebuild and commit in `tools/land.sh` and the no-world-bake `phase_props` path
  in `tools/land_package.sh`. A props-only change must reach the same step and its consumers.
- BAKE.131 owns which props a room gets. PERF.36 owns their inclusion in room tiles and runtime loading.
  When 8t takes props it consumes these pieces without deciding them again. Only final exporters write binaries.

## Validation

There is no props tag today. Use `props` as the proposed tag and update this command if registration chooses
another. After registration set `work` to a prepared scratch run with all preceding steps and their store current.

```sh
python3 -m bake.step_folders try props --work="$work"
```

Compare per-room props, variants, removals and hand overrides with the old writer's decoded layer.
Exercise both landing cases and verify neither invokes `tools/props_bake.sh` or commits generated props.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

See `tools/lib/props_dump.gd`, `tools/props_bake.sh` and [PERF.36, Ownership](../perf/PERF.36.md#ownership-2026-12-11).

## Handoff / resume

Updated: 2026-12-13
Commit: branch feat/bake-606-props (worker w606; the owner reads the SHA from `git ls-remote origin feat/bake-606-props`)
Implemented: release step `props` (tag `props`, after 2p, before 3l): `bake/props/` (decide.py is the old tools/props_bake.py plan(); word_rules.py is
the Python port of RoomProps.derive()/derive_variant(), checked against the Godot dump of all 30,057 rooms: 0 differing; transform_props.py is the
transformer, whole-map reach; pieces `props_room`, `props_room_why`, `props_report`; pieces.py reads them). Registered in recipe.py, folders.json,
release.sh. Removed: data/overlays/props.json.gz, tools/props_bake.{py,sh}, tools/bake_props.gd, tools/lib/props_dump.gd, tools/props_files.py, the
layer from ingest, overlay_defaults.DEFAULTS and bake_inputs.INPUTS, the rebuild-and-commit in land.sh, phase_props in land_package.sh and
tests/test_props_layer_fresh.py (replaced by tests/test_props_step.py: registration, declared reads and data, freshness through the pieces).
Overlay.load(props=) lays the pieces after readings_sides.json for steps 3, 3r, 6w and 8s (they declare props_room in their reads). The Godot steps
(3l, 4, 6e, 6w, 8s, 8, 8t) are handed the pieces as a layer in their own tmp/ (step_folders.run sets INDEMMA_PROPS, bake/props/pieces.py
write_layer(), MapOverlay.shipped()); the game reads them in overlay.var (step 8). Tools that read the layer read the pieces (pieces.load()).
Validation: the decoded props.json.gz as the reference: per-room props, variants, removals and hand overrides equal (30,057 rooms, 30,420 items, 0
differing). A removed rule moved 30 pieces; an unchanged run computes nothing (3 s against 22 s). Rule tests: tests/test_props_step.py.
Next action: the owner's merge with perf/36-props (see below), one bake, then `RoomProps.derive()` in Godot (tools/found_gd/rooms/room_props.gd) stays only as
the Godot test fixtures' stand-in (tests/props_layer_fixture.gd): retire it when those take the pieces.
Blockers / unverified: the Godot readers still need the layer file until BAKE.127/BAKE.128 port them (it is made in the step's tmp/ from the pieces, never
kept); step 1 (found, outside the folder rule) reads no props layer now: its `facts.sky` is an input of this step, so found is judged on the last
committed props no longer (BAKE.130 owns found).

perf/36-props (read, not edited): its 8t producer reads props through the overlay (MapProps), not a file; what must change there: nothing reads
data/overlays/props.json.gz; 8t keeps `("store", "props_room")` in its reads (ROOM_TILES_READS) so Godot gets INDEMMA_PROPS and a changed room's
props change its `overlay` bytes (bake/room_tiles/produce.py stamps) and so only that room's tile; if its prop rows become a kind, they take
their items from props_room pieces and decide nothing again.

## Refresh 2026-12-22

Landed 2026-12-13: 7cb77b4cb4. The step `props` runs from bake/props/transform_props.py. It is part of every release bake since. Left: the shared proof of FEAT.586 (a bake without Godot): a cold bake compared, a one-room edit against a clean bake. Reviewed before landing (the record did not say so): PASS with warnings, in batch a (<storage>/bake-split/neon/REVIEW-batch-a-v2.md).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
