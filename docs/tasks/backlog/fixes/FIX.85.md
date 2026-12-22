---
id: "FIX.85"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.85"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1627-1632"
closed: "2026-10-15"
---

# FIX.85 A prop taller than its building's lid: what is left

## Current triage

Prop/lid work partly fixed; remaining stated over-tall props must remain separate acceptance cases.

Evidence: ["TODO.md:1627 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1627–1632

- **FIX.85 A prop taller than its building's lid: what is left** *landed 2026-10-07 (397f94b8)*: buildings_smoke is
  green; a prop under a lid is drawn smaller to stay under the eaves (one prop map-wide: the tree the game lists in
  Ranger's Quarters, 8040, at about 0.8). For the user: keep the small tree indoors, or judge the `indoor: false` prop
  rules by the room's roof instead of its terrain, which removes it and changes other roofed CITY rooms' props (not
  counted)? buildings_smoke still samples every fifth building (the whole survey takes about 3 minutes).

## Handoff / resume

### 2026-10-15 night-props (branch night/props): the question, counted

What is left is the user's choice, not a fault: `MapProps.under_eaves()` (src/runtime/rooms/map_props.gd, called from build()
for every prop but a span or a doorway, and in arrange_along()) still draws a prop under a building's lid small enough
to stay under the eaves; the one case is the tree the game lists in Ranger's Quarters (8040).

The alternative, judging `indoor: false` rules by the room's roof (RoomSky.look_sky_of() not open) instead of its
terrain (`RoomProps.applies()`, tools/found_gd/rooms/room_props.gd:418, UNDER_ROOF at :28), counted headless on adra.xml with the
shipped layers (scratch census; props the room holds today from an `indoor: false` rule, in rooms whose terrain is not
under a roof but whose sky is): **35 rooms, 45 props would go**: flowers 18, herbs 10, signpost 3, bench 2, fence_run
2, stumps 2, tree 2, flag, landing, palisade, ruins, spring, tent. Terrain CITY 24, FOREST 4, WATER 2, FIELD 2, ROAD,
SHALLOW, UNDERWATER; sky roofed 26, underground 9. Examples: Ranger's Quarters 8040 (tree), A Nice Garden 102596 and
Overgrown Garden 102587 (flowers, herbs, bench), Herb Shop 108515 and Herbalist 8039 (herbs), The Rivendell Smithy
8012 (signpost), Rough Barracks 14422 (tent), A Veranda by the Gardens 103153 (flowers), An Oaken Trunk 109118
(stumps, tree), Trail at an Iron-bound Gate 115477 (palisade).

Recommendation: keep the small tree (today's behaviour). The roof rule would take flowers out of gardens and verandas
and herbs out of herb shops, which their words call for. If any of those 45 are wrong, they are better suppressed one
by one (the overlay's `suppress`) or by a rule's own `not` words.

Question for the user: keep the small tree in Ranger's Quarters (and the 45 props above as they are), or judge the
outdoor rules by the roof and lose them?

Long tier (not run tonight): buildings_smoke still samples every fifth building; the full survey takes ~3 minutes.

### 2026-10-15 night-props2 (branch fix/props2): decided, nothing drawn changes

**The user's decision (2026-10-15), "Draw the trees":** keep drawing the listed outdoor plants small enough to stay
under the roof, as today: the small tree in Ranger's Quarters (8040) and the 45 props in the 35 roofed rooms counted
above stay as they are. The `indoor: false` rules keep being judged by the room's terrain (`RoomProps.applies()`), not
by its roof; `MapProps.under_eaves()` keeps sizing a prop under a building's lid. No code change; status `done`
(decided, nothing drawn changes). A wrong one among the 45 is suppressed one by one (the overlay's `suppress`) or by
its rule's `not` words, as recommended above.

Long tier still open (not this record's): buildings_smoke samples every fifth building; the full survey is ~3 minutes.

