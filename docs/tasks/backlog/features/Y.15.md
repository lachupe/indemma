---
id: "Y.15"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.15"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5664-5701"
closed: "2026-10-29"
---

# Y.15 Waterfalls

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5664–5701

- **Y.15 Waterfalls** (2.8; M; low-medium): a new effect in 96 places.
Built 2026-10-04 (tools/readings_water.py, src/runtime/world/waterfalls.gd) and 2026-10-10 (package 5: storey falls, falls in a stream's channel; tests/waterfall_addons_smoke.gd), unseen; history in docs/history/todo-done-2026-10.md
  - Open questions: the look (width, opacity, spray) waits for a live look or an off-screen capture; most falls lie on
    the eased slope between two rooms (median drop 2.5, steepest median 0.7), so a true curtain wants a drawn cliff
    (Y.18): wanted there? Falls between world storeys (down/up exits) never draw, since the world draws one storey at a
    time: hang a sheet into the storey not drawn? Land rooms beside a stream (27 "neither room water"): draw them too?
  **The user, 2026-10-04:** yes to a cliff step drawn under each fall (a curtain over rock where the words say
  waterfall); yes to falls in the stream's channel beside the 27 land rooms; yes to falls between storeys (the sheet
  hangs into the storey that isn't drawn).
  **Two of the three built 2026-10-10 (wire what's read, package 5, branch readings-p5-built), unseen.**
  Not counted on adra.xml (the --census run is slow): how many of the 27 land rooms and the 10 storey falls now draw.
  The 5 storey readings with no side (readings_water.py drops them) still draw none.
  **(3) The cliff step under each fall is package 6's (the bake changes the land; not built here).** What the bake
  needs, from this package: its input is data/overlays/readings_water.json's `waterfall` entries (123 rooms: the room,
  its `side` or "" for the largest drop, `partner` across/down/up, `role` top/foot); per fall across a side, the step
  between the top's and the foot's ground made at least a cliff's (over 2.56, GroundEdges.cliff_side()) where the words
  say waterfall, the foot lowered rather than the top raised, the step's line wandering (no straight edge); the client
  then needs one rule change, outside the bake: a fall's side counts as a cliff side though a way crosses it (today a
  way up or across keeps a side a slope), so the curtain hangs over the faceted rock. waterfalls.gd already lays its
  sheet down a drawn cliff's face. Falls between storeys need no step. Not touched here: map_elevation.gd,
  world_bake.py, data/world.
  **(3) left over by package 6's bake (2026-10-10):** the bake reads no input for it (bake.json's hand `drops` are for
  sides with no way); deepening the 123 falls to a cliff's height along a wandering line is new world_bake.py code
  (read readings_water.json's `waterfall` entries, lower the foot), then a bake of its own. Not built.
  **Hand fixes 2026-10-10 (the falls package, branch falls-hand-fixes):** the readings gave five rooms of three falls a
  partner between storeys whose up or down exit leads to the room beside, not over or under, so Waterfalls.place()
  skipped them ("the room it falls to is not drawn over or under it"): hand `waterfall` entries in
  data/overlays/readings.json (partner across, the true side) for the Stair Falls 116235 / 14975 (across the corner
  they share: the new hand `corner`), Rapid Water 7431 to Below a Waterfall 7457, and the Glanduin 12354 / 12353
  (MAPEDIT.25). No map-wide rule. **For later:** by MMapper's cells, 5 more rooms of 4 more falls share that skip:
  A Pool beneath the Waterfall 16444 / At the Top of a Waterfall 16426, Top of the Falls 15666 (to 15667), Above a Small
  Waterfall 21858 (to 21857), Bottom of a Waterfall 8210 (to 8211). Either more hand entries like these, or
  readings_water.py writes `across` with the side the exit's room lies on where it is not stacked; not decided.
  The hidden way between Branch to River Bruinen (7430) and Below a Waterfall (7457), a DOOR + HIDDEN exit with no door
  name, hung a boulder (door_look() fell back to the words and the land: rock); now open by hand (`boundaries` none on
  both sides, RoomSides.stated_open()), passing behind the fall's curtain.
    - Open questions: should hidden doors with no name generally draw no leaf (the way open, or only a gap in the
      bank), rather than what their words and land make of them? Not changed yet.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
