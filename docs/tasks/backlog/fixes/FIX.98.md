---
id: "FIX.98"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.98"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1460-1465"
closed: "2026-11-02"
---

# FIX.98 A way up on a side beside an exit along the ground: the stair at the side's end, the wall open at its middle

## Current triage

Up-way plus horizontal exit gives duplicated opening; inspect current facing-way changes before new gap work.

Evidence: ["TODO.md:1460 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1460–1465

- **FIX.98 A way up on a side beside an exit along the ground: the stair at the side's end, the wall open at its
  middle** (F M · U M · I M · C M) *branch `looks`, 2026-10-08; not counted, not chased*. Where a room's way up and
  an exit along the ground cross the same side (`joined`, RoomWays.place_on_side()), the way stands beside the side's
  middle and the wall keeps the exit's opening at the middle (WayOpenings.plan() places no piece on a side with an
  opening). Where both lead to the same raised room that is two openings for one way. Count them and say what the
  exit along the ground is drawn as there.

## Handoff

### 2026-10-15, night-ways (branch night/ways)

Counted (adra.xml, the layout as loaded; probe `storage/night-2026-10-15/ways/probe_joined.gd`, output `joined.txt`):
of 1161 border ways (LayoutLand.border_way()), 92 are `joined`; 36 of those are a river's way up to a bridge over it
(LayoutLand's bridge ways carry `joined` with no exit across the side) and are not this case. The other 56 cross a side
that an exit along the ground also crosses to the same room: 53 with both rooms under the sky, 3 indoors (the caves'
Whispering Grotto 111384 up to Ledge above a Large Cavern 111388 and back, The Tunnel 110064 down to 17496). Kinds:
slope 28, climb 14, hole 8, stairs 3, tree 3. Rises 2.0 to 4.6 (one -6.96).

What the exit along the ground was drawn as there: MapElevation.across() gives `joined`, so no face: the ground runs on
over the side as one slope (16 middle to middle; under SteepWays.STEEP_STEP, so no painted path or rock steps), and
indoors the wall keeps the exit's doorway at the middle (RoomSides, `through` is false where there is no face). The
way itself stood at the side's end (RoomWays.place_on_side(), `joined` branch, tools/found_gd/ways/room_ways.gd:701): a second way
for the one climb, beside the walked slope or beside the doorway.

Fix (tools/found_gd/layout/room_layout.gd, ground_way(), placed_ways()): such a way is the exit's. Under the sky a walked way
(slope, stairs, climb; GROUND_EASED_KINDS) is placed as an eased climb: nothing stands, its mark at the side's middle
(44 ways). Any other (hole, tree, the 3 indoor ones) stands at the side's middle, in the exit's own opening. Both
rooms of a pair agree (the test's side-pair check: 135 pairs, 0 apart). place_on_side() itself is unchanged.

Test: tests/way_placement_smoke.gd (map): 56 found, 44 eased, none off the middle; with the old room_layout.gd it is
red (none eased, all at the side's end). Status needs-verification: what is drawn changes, nobody has seen it. Look
at Grassy Slope 542 / Blue Mountains 543, Small Footpath 7041 / Small Rise 7073, Thorny Brush 5174 / 5214 (eased now:
no slope model at the side's end), Whispering Grotto 111384 / Ledge 111388 and The Tunnel 110064 (the way at the
middle of the side, in the doorway). Question for the user: is a hole or a tree on such a side right at the middle,
or should those keep the side's end? No found-layer refresh needed (places are not stored in found.json).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
