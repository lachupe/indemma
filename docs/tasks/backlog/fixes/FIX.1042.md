---
id: "FIX.1042"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a1c6f4414b4b 2026-12-12"
closed: "2026-12-16"
---

# FIX.1042 — way_placement_smoke red on main: a stale stacked-pair check and default ways in the south half
## Goal and scope

tests/way_placement_smoke.gd (map tier, not in the after-bake set) is red on main's world and on the pkg15bake world:
- "Every stacked pair's two ends stand at one point: 15 of 802 apart": the check compares the two rooms' own spots, the
  rule before a379302a74; FIX.1032 names it stale. Port it to one point of the plan, as tests/test_way_columns.py has it.
- "No way placed by default stands in the south half": main 6600:down; the pkg15bake world 17502:up, 95818:up. Likely the
  FIX.1032 rule (a way up to a stacked room stands inside the room above's rectangle) against the default rule (north
  half); decide which rule owns a way up under a room above and make the check ask it.
- main only: "the lower end's way up is drawn there and the upper's way down is the arrow alone: default / default" and
  "described / default".

Real fault or stale test: mixed; read from the smoke's log, 2026-12-10 (Bug Fixes), runs alone with MUME_WORLD_FINE on
both worlds.

## Acceptance

- The game reads both ends of a linked way at one point of the plan, including rooms with different rectangles.
- A default way up can stand in the south half when its footprint is under the stacked room it leads to.
  Bridge decks use their own rule. The existing north-slot and plate checks still apply to the other defaults.
- Both ends of a ground way agree on its plan and drawer, and each end draws or shows an arrow as the plan requires.

## Validation

- `tests.test_way_columns` passed against the stored main world. A read of the same world's baked records
  found no plan, rise, or drawer discrepancies across 739 ground pairs.
- Run `way_placement_smoke` by name with the matching map seed and baked world, then run the gate. The user runs both.

## Decisions and evidence

- `WayRules.column_under()` owns the link and writes `column` (a379302a74, fact `way.vertical`). The old smoke compared
  local coordinates and inferred links from the room graph. Its replacement reads the named link and checks the anchors
  the game reads through `RectIndex.room_transform()` in a common frame. `test_way_columns.py` still checks the serialized
  ends independently, including its spiral and shell-seated geometry exceptions.
- `WayRules.stacked()` identifies the room above and `WayRules.under()` supplies its placement bounds (FIX.1032).
  `placed_by=default` records the initial slot choice. That slot can be south after the upper room constrains it.
  The smoke asks `stacked()` and tests the baked footprint against the upper rectangle with `WayRules.piece_rect()`.
  The footprints for 17502 and 95818 fit under their upper rooms in the stored main world. 6600 down is a ground
  ladder's arrow in that world. FIX.1072 (911b2e00e9, from `fix/bridge-way-reach`) already makes `stacked()` exclude
  deck pairs on main. The smoke uses that owner without duplicating its deck logic.
- The `default/default` (14975/116235) and `described/default` (108025/109181) errors came from the smoke's placement
  probe. In the baked records the first pair shares a ladder of about 10.43 units of rise and the second shares steps of
  2.50 units. The lower room draws in both pairs, and the upper room has the arrow alone. The smoke reads the game anchors
  through `RoomAnchors.placed_ways()`. Its general check validates plan agreement, rise against the recorded endpoints,
  and draw/arrow roles with `GroundWays.drawer()` and the landing flag. A made-up pair checks that a ground piece climbs
  a gap. These invariants replace the fixed room IDs, their baked rise thresholds, and the old minimum of 200 ground pairs.
  The smoke still requires ground pairs to be present so a missing input cannot pass silently.

## Handoff / resume

Updated 2026-12-11. Round one is `e7a094d1b9`, tested after merge `0322a09ad0`. The gate passed and the named map smoke
still reported the north-slot assertion for `111350:down` and `6056:down`. Round two is uncommitted on `fix/1042-codex`.

The `way.vertical` owner is `bake/steps/bake_ways.gd`, which uses `WayRules` for placement. `RoomAnchors.placed_ways()`
reads `WayRecords.ends()`, whose decoder takes `at` from the row and decodes `arrive_off` separately. The baked `at` is
`[east, north]`, so `-1.70` and `-1.31` are already south. `WayShape.point()` negates north into Godot Z, which gives
footprint centers at Z `+1.70` and `+1.31`. The smoke's hemisphere measurement agrees with the bake.

Both ends have `plate_fit=moved`. Their plates can fit openings in the north half, but those spots overlap the room's
standing spots. The recorded south openings fit their plates and leave the standing spots clear. When moving a way to fit
its plate, `WayRules._fit_on()` searches both halves for a clear opening before allowing overlap (716a4bd0b3). The smoke's
coarse grid scan only checked the plate rim and treated the occupied north positions as eligible.

The smoke now calls the owner's opening search with the clearance of the recorded footprint. A plate-fitted south end
still fails when a north opening can provide at least that much clearance. The plate-fit assertion still checks where
the end actually stands. `WayRules.opening_search_radius()` exposes the radius calculation used by the bake. A synthetic
plate exercises the preference for a clear south opening, and a wider plate proves that a clear north alternative is caught.

The baked-data audit reproduced the original two failures and found no north candidate meeting the clearance requirement
for any of the 29 default down ends in the south half. The Python way-record, column, support, cave-shell, census and
ownership tests passed, as did GDScript lint against its baseline.

Round two is committed (318e30c4a8) and merged with main. On the test machine the named smoke passed with the stored
world: the north-slot assertion is empty, and 29 plate-fitted south downs (111350 and 6056 among them) print as the
warning, each with no clear north opening on its plate. No bake: the change is the smoke's measure and an extracted
`WayRules.opening_search_radius()` with the same arithmetic.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
