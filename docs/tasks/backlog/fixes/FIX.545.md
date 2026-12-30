---
id: "FIX.545"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/havens-town-wall-1223"
worktree: "mume3d-havens-wall-1223"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-havens-wall-1223", "branch": "feat/havens-town-wall-1223", "started": "2026-12-23T08:18:56Z"}
track: "House kit track"
---

# FIX.545 — Grey Havens: city wall on the land sides only, open harbours; a white elven town-wall set
## Goal and scope

The user, 2026-11-16, on the Grey Havens pictures (Small Cove 1714): "The walls are not elven, right?", "I actually thought
there was an elven town wall kit", "check the descriptions of both harlond and farlond. Both have very open harbours, may be
there is not much of walls"; then, to both proposals below: "Yes, both, but probably write a ticket".

Two parts, both in the Grey Havens area (278 rooms, Harlond on the south shore of the Gulf of Lhun, Forlond on the north):

1. The ring (bake/city_ring.py, FIX.535) stands on the towns' land sides only; the gulf side stays open. The wall reaches the
   shore and ends there. Today the ring closes the shore too, with walled boxes and gaps round Small Cove 1714 and Small Beach 1770.
2. A white elven town-wall set: a wall run, a watchtower and the gates the words name. Until it lands the ring keeps
   Town_Wall_Stone_Module (grey, crenellated, mannish), at most tinted white.

Owned: bake/city_ring.py (one owner of a town's wall); the model through the model request file.

## Acceptance

- Harlond and Forlond: a ring on the land sides, joined to the shore at its ends; no ring piece on a room facing the gulf, a
  beach, a cove or a pond.
- The rule is read from the words, not inferred from terrain (the user's "exceptions from words"; the sea beside a town is
  otherwise no exception, FIX.536).
- The elven set is drawn for Grey Havens' ring once it exists; none of Tharbad, Fornost or Bree changes.

## Validation

tests/test_city_ring.py for the open-shore rule. A preview_bake --steps=land with captures of 1714, 1770, 1612, 1617, 1122, 146
and 1752. Plain quick_gate and handover_check.

## Decisions and evidence

The words (the map's descriptions, 2026-11-16):
- Harlond has a city wall: "High and marvellous, white marble-walls tower up above you" (East Gate 1122; the gate is "the finest
  wood and sheathed with silver and mithril"); Rampart Road 1608-1611 and 1622 follows "the great wall surrounding the city ...
  some twenty feet high", with watchtowers and stairs on it; "the city wall that separates The Grey Havens from the wilderness" (1610).
- The wall ends at the water: Path along the City Wall 1612 "follows the city wall and continues towards the shore of the Gulf of
  Lhun"; Rocky Shoreline 1617 is closed by "large rocks and the nearby city wall".
- Forlond has one: "The great, white stone walls that surround the city break only here, and in that gap stands a huge, iron
  gate" (Before the North Gate of Forlond 146); Forlond's North Gate 1752 is "solid oak and banded with strips of iron".
- No room on the gulf side (coves, beaches, docks, ponds) names a wall. Piers, quays and docks already get none (the ring's
  WATERFRONT names).

No elven town-wall model exists (searched assets, 2026-11-16). What there is: wallkits/elven (building walls),
low_walls/low-wall-elven (a garden wall) and props/meshy-ks2/Tower_Small_Elven (a small tower).

Model request (for the model request file; check the made Meshy models first): white marble, Eldar of Lindon, tall, smooth,
graceful. A wall run 4 m long, about 6 m (20 ft) high with a walk on top. A slender round watchtower. Harlond's gate in silver
and mithril on fine wood, Forlond's of oak banded with iron. Muted and Tolkien-like, no fantasy glow.

Already in fix/towns-fail (2026-11-16): no gatehouse on a way out into the water (1714, 1770 had two in the shallows).

## Handoff / resume

Updated: 2026-11-16 (Europe/Riga)
Commit: none
Implemented: nothing yet (ticket filed at the user's word)
Validation: none
Next action: the open-shore rule in city_ring, then the model request
Blockers / unverified: the model waits for the user's yes on the request

## Fix 2026-11-22 (branch fix/harlond): Harlond on its land, its walls off the water

The user, 2026-11-22: "Harlond standing outside, in the water" and "Harlond's walls all over beaches".

Seen before (off-screen, main 49bddaab8; arch `storage/harlond-fix/before/`): inside the Grey Havens instance Harlond was an island.
The sea lay right under Rampart Road's east wall (1607-1611, 1622), under the south wall of Valinor Street and Main Road
(1640-1642, 1639, 1632, 1631) and round the rooms south of them (Havens Park 1623-1625, Cirdan's Home 1691, Guard's Mess Hall
1692, the Vineyard 1695). So every city-wall run and tower stood on the waterline, like a sea wall on a beach. The quays
(1651-1655, 1661, 1662), the piers and the Light Jetty had no ring already: that was right. The outside town model west of
Harlond East Gate 1122 stands on the world's shore: that was not the fault.

Cause: the frame's sea is the world's sea mask (bake/frame_land.py lay_sea(), `sea_at`). The mask puts the coast on Harlond's
own land: everything east and south of the town is sea there (the coast study's C2, FEAT.258 "outside this ticket"). The
ring (bake/city_ring.py) is right by the words: Rampart Road follows "the city wall that separates The Grey Havens from the
wilderness" (1610). The south wall has its Watchtower 1703 ("a commanding view of the mountains of Ered Luin to the south").
It stood in the water only because the land behind it was sea.

Fix: a hand's land (frame_land.HAND_LAND), the same kind of hand entry as HAND_SEA. It holds no sea, whatever the mask or a
hand sea says. For space:the-grey-havens it covers the land east of Rampart Road (x >= 48) up to the north edge of its corner
room 1611, where the wall meets the shore, and the land south of the town from x 38 (the quays at x 37 keep their sea west and
south). The gulf north and west is unchanged. Test: tests/test_frame_land.py HandLand.

Offline check (arch, `python3 -m bake.frame_land` on main's world): main's code reproduces the baked frame_land.bin byte for
byte. With the branch, only space:the-grey-havens changes (5136 points from sea to land). After pictures (main's bake with the
branch's frame_land.bin dropped in; arch `storage/harlond-fix/after-land/`): the town now stands on land east and south,
with its walls on land; the sea is north and west.

Bake: yes (frame_land.bin, the sides stage). After the landing take: overview-top 1652 orbit 0:1.35:260,
overview-oblique 1652 0.6:0.7:220, inside-1607 -1.57:0.7:60, wall-1612 0:0.8:60, gate-1122-wide 1122 0:1.2:300.

Left open:
- The north wall on 1611/1612 (with the corner tower) still stands at the shore, the gulf right beyond it. The words put it
  there: 1612 "follows the city wall and continues towards the shore"; 1617 is closed by "the nearby city wall". It ends at the
  Rocky Shoreline 1617, as this ticket's acceptance asks. If the user wants no wall at all along the gulf there, add a shore
  hand line for "1611 north", "1612 north" in sides_hand.json.
- The new land is a plain flat ground with no dressing. That is FEAT.259/261.
- Forlond and the elven wall model: not touched.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> the gulf side of 1611 is still walled: a grey crenellated mannish wall with a round tower runs along the shore, and no white elven wall set is used

Look at: room 1611 north and the Harlond/Forlond shore: the ring stops at the shore, the harbour side open; a white elven wall or at least a white tint

Pictures:
- <storage>/ticket-shots/2026-11-25-0347/FIX.545/1611-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.545/1611-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.545/1611-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.545/1611-close.png

## Fix 2026-11-25, part 1 (branch fix/solo-batch-1, solo batch; decided alone, the user away)

Part 1 (the ring on the land sides only): bake/city_ring.py open_shore(). In a harbour town (one of its rooms' names is a
pier, quay, dock, cove, beach: harbour()), a side of the ring's outline that faces water within a few units beyond the ring's
line, is no gate, and whose own words name no wall on that side stands open: the ring ends at the shore. Every other town
keeps FIX.536 (the sea beside a town is no exception). The frame's sea was invisible to the ring (a frame's ground has no water
sheet), so side_frames.flat_ground() now carries the frame land's water (frame_land.Land.water_points()) for this check.
Decision: 1611's north and 1612's north lose their gulf-side wall and the corner tower there. Their words name the wall
("north-east corner of the city wall", "follows the city wall ... towards the shore"), but no sentence of theirs names a wall
on the north side, and the user's ask was the gulf side open. Forlond's gulf sides (1722, 1728-1736, 1764-1767 ...) open the same way.
Test: tests/test_city_ring.py (open shore).

Part 2 (the white elven town-wall set) is parked: it needs new models (a model request, the user's yes on the spend). The ring
keeps Town_Wall_Stone_Module until then.
A corner named in the words ("the north-east corner of the city wall", 1612) names no side (COMPOUND_SIDE).
Pictures (preview bake, off screen): `<storage>/solo1-shots/r2/1611-play.png` (no ring or tower along the gulf; the ring's east
run ends at the shore), `r3/1612-play.png` (no ring; the street's own low white elven wall still edges the quay there),
`r2/1666-play.png`, `r2/1667-play.png` (open quays), `r3/1735-play.png` (Forlond: the gulf sides open; one crenellated run
stays on a room whose side is not on the outline's water check, left as is).

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The east ring is still the grey crenellated Mannish wall (no white elven set). Along the harbour shore north of 1611 stand a white wall run and an olive slab, so the gulf side is not open. Beyond the east wall lies a flat grey void plane with stripes.

Look at: 1611 north shore walls; the east ring's kit; the grey striped plane east of the wall (play-south)

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.545/1611-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.545/1611-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.545/1611-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.545/1611-close.png

Capture rooms: 1714, 1770, 1612

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 49bddaab8; fixed/closed by done ticket MAPEDIT.917; BUT stage_
- the branch field was: fix/solo-batch-1@483b88626

## State (2026-12-17, old-bugs batch 8)

- Part 1 (the ring on the land sides only) is on main. The `ring` header of main's side_pieces.bin shows 1611:north and 1612:north
  open as `shore`, 1714 and 1770 sides open as `waterfront`, and the east run 1607-1611 and 1622 standing (bake/side_pieces/city_ring.py
  open_shore(), harbour()). The verifier's "white wall run and olive slab" at the shore is the street's own low elven
  course and the corner's gap. Its owner is MAPEDIT.915 (open).
- Part 2 (a white elven town-wall set) is still open. It has no row in docs/model-requests.md and no owner. It needs a model request and the user's
  yes on the spend. Until then the Grey Havens ring is `stone` (Town_Wall_Stone_Module). The ticket stays open for part 2 only.

## House kit check 2026-12-30

Part 1 (the ring on the land sides) is on main. Stays open for part 2: in tonight's world the Grey Havens ring is still plain stone, not the white elven town wall.
