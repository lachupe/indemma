# 0167 — Bree sits at the foot of a gentle Bree-hill with a steep back, ringed by its dike and hedge
Status: accepted
Date: 2026-11-29   Decided by: the user
Tags: cities, icons, land, instances   Tickets: FEAT.200, FIX.308, FEAT.146, FEAT.137

## The user's words
> I think it should probably be a special form of the hill - slowly raising away from bree. I.e. from, lets call it so, 0 level at bree may be pony inn, then to max height far from city and then drops in height like 5-6 tims faster.

> 2 as the lore says

(the second answer to: the town's edge, the lore's dike and hedge or a town wall like the other towns)

Earlier in the same exchange the user OK'd building Bree's outside from parts in place of the single village model ("Sounds good, go on", "Looks good").

## Context
Bree's outside was one Bree_Village.glb model on a flat cell, Bree-hill a separate round summit (LH.5) beside it, lowered twice on 10-30; inside, all 195 rooms stood on one level. The 10-28 prototype (FEAT.137) raised the streets but left the houses at the old level. The lore (The Fellowship of the Ring) puts the town on the hill's west flank, houses looking west, "a deep dike with a thick hedge on the inner side" in more than half a circle from the hill and back to it, the West-gate where the Road crosses.

## Decision
- Bree-hill's form: level 0 at the town (the Prancing Pony and the road), a long gentle rise away from the town to its top, and a back face 5-6 times steeper. Outside: summit LH.5 with `steep` toward the north-north-east, its gentle radius about 5 times the steep one, top about 6 over the road. Inside the instance: room `elevation` lines (tools/place_by_hand/bree_hill_1129.json): gates, road and Pony 0, rising north to a plateau with the crest and the hobbit holes, a steep drop in the last rows above the north foot; every house on its street's floor.
- The edge is the lore's: a hedge on the inner side of a dike, round the west, south and east, open where the hill closes the ring; a gate in the hedge at the West-gate, the east road coming in with no gate. Built as the gem's `enclosure` kind "hedge" (HedgeRing) and a several-sided `ditch` with gaps where roads cross.
- Bree's outside is the composed gem gem.bree (houses, the Pony, the gatehouse as parts) on its cell at the road level; the single Bree_Village.glb model is no longer its look.

## Why
The lore and the room words: the town lies on the hill's foot and flank, the hill rises behind it; the dike and hedge are Bree's own defences ("A sizable dike and a towering hedge that appear to comprise Bree's natural defences").

## Consequences
- Refines 0151 (a hand-named model is drawn as told): the user retired Bree_Village.glb from Bree's look; the model stays installed.
- Follows 0154 (city icons in order) and 0158 (an icon between two rooms stays out of their middle thirds).
- Open: the real Prancing Pony model (a stand-in house today; kept models not installed); hobbit-hole doors in the outside slope; whether the upper flank needs a second linked gem.

## Sources
FIX.308 (LH.5 rounds 1-6), FEAT.137 (the 10-28 prototype), the Cities Icons session's Bree study (2026-11-29, summarized in the commits of feat/bree-hill-1129); data/overlays/gems_hand.json gem.bree; data/overlays/land_hand.json LH.5; tools/place_by_hand/bree_hill_1129.json; src/runtime/rooms/hedge_ring.gd.
