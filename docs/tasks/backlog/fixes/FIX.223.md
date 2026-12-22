---
id: "FIX.223"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.223"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.223 — Grey Havens: a strip of the instance surround's ground runs north through the gulf from the north wall
## Goal and scope

The user, 2026-10-15, in-game screenshot at Shipyard (MMapper #1667, Grey Havens, grid (43,-82)), camera looking north
over the gulf: "a long pale strip of land runs north through the middle of the water, with jagged stair-stepped edges,
sea on both sides. Is this strip in the middle remainder of the rocks in the water? Will it go away after rebaking?"

What it is: not the world bake, not the rocks, not the rooms' cells, not sea_sides_hand.json. The Grey Havens are an
instance (frame patch:mume:10231973); in it the world's land is hidden (world_capture: "land hidden") and what stands
round the rooms is the instance's surround (src/runtime/world/instance_surround.gd): ground of the land it is entered from,
and the sea (FIX.69 "the instance sea") seeded beyond the waterfronts' water sides (Fish Quay 1664 north, Fishing Pier
1618 north and east, the wharves) and the open water rooms. The shore rooms between them along the north wall (Spider
Yard 1665, Spider Garden 1666, Shipyard 1667, Sandy Lane 1620, Rocky Crag 1619) seed no sea, so their ground reaches out.
Cause of the strip: InstanceSurround.Field finds the holes near each tile by a flood outward tile by tile from the tiles
the holes overlap, each tile keeping the holes of the first tile that reached it. North of those shore rooms the tiles
were reached first from the rooms' own tiles and kept only them; with no sea hole among a point's candidates its sea
share was 0, whatever the sea seeds a cell or two to each side. So the ground ran on north to the edge of the body and,
on its rim, the skirt, out to the horizon, in a strip whose sides followed the flood's tile by tile partition: the
stair steps a room across (the user's rule: nothing natural on a cell line).

Rebake: no. The bake (data/world/*) is not drawn inside the instance at all, and the land bake on branch
worktree-agent-a912028c11e0dbb07 (MAPEDIT.8-11/23 Misty Mountains and Weathertop lifts and raises) leaves the gulf as it
is: its classes.bin is byte for byte the same over x 40..64, y -90..-62, the whole gulf already sea in both.

## Acceptance

- From Shipyard (1667) looking north: the gulf one sea out to the horizon, a short beach of the surround's ground under
  the north wall along a wandering line, no strip.
- The surround is sea 6 and 9 cells north (4 is within the beach) of 1666, 1667 and 1620 (tests/waterfront_smoke.gd).

## Validation

tests/waterfront_smoke.gd (the new FIX.223 checks), instance_sea_smoke; tools/quick_gate.sh with them.
Pictures off screen (xvfb, shipped layers, noon, Forward+) in /home/aza/mume/captures-2026-10-15/strip/:
STRIP-1667-*-before.png against STRIP-1667-*-after.png.

## Decisions and evidence

Fix: Field also floods the sea's holes alone (nearest_sea) and candidates() takes both, so every tile knows the
nearest sea as well as the nearest dry hole; the sea's share then follows the true distances over the surround's
wandering line (BLEND, WANDER) as it always meant to. Only frames with a sea are touched.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: havens-strip
Commit: see the branch head
Implemented: InstanceSurround.Field.flood() and nearest_sea; waterfront_smoke checks.
Validation: see the batch handoff in MAPEDIT.37 / this record's last section.
Next action: the user's eye at Shipyard (1667) looking north.
Blockers / unverified: other instance harbours (their sea now also reaches tiles first reached from dry rooms) not
looked at one by one.
Proposed TODO / changelog text: The Grey Havens' gulf north of the shore is sea to the horizon; the strip of ground
with stepped sides was the instance surround's tile flood, not the bake.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
