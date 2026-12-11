---
id: "FIX.1042"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "fix/1042-codex"
stage_note: "Smoke changes in the worktree. Waiting for the map smoke and gate."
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

Updated: 2026-12-11 CET

Commit: dirty `tests/way_placement_smoke.gd` and this record on `fix/1042-codex` at 6013cddf92. Git refused the read-only
worktree index. Target main ae23a26843 already includes 911b2e00e9.

Implemented: shared-plan linked ends, south-half footprint checked against the room above, and ground ways checked through
the game reader. The made-up south landing exercises unequal room rectangles. A failed map load now reports its error before
the geometry checks start.

Validation: Python column and way-record contract tests, GDScript lint, and task-index check. The map smoke and gate await
the user's run. The smoke stays parked for named runs.

Next action: verify on the integrated main rules with the matching baked world. The final commit requires the
`Fixes: FIX.1042` and `Co-Authored-By: Codex <noreply@openai.com>` trailers in that order.
