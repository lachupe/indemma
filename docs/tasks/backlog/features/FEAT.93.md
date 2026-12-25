---
id: "FEAT.93"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.93"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.93 — Marshes: shallow green wetland, water only where the words say, no white grid streaks
## Goal and scope

The user, 2026-10-23, at Soggy Plains 4775 (screenshot): "The marshes are not as bad as i thought. They just used to look
not as deep as right now. more like the greeny patches with some more water in them." Decided the same day: a rework (a
feature, not a restore). FIX.262's bisect (items 1-3, fix/262-water-bisect 9e3ff84f8) found the water unchanged since before
the mountain work (69c03f197), so there is no older look to bring back.

Marshes become a shallow green wetland: wet ground with grass, reeds and bushes, water lying in patches between them. How
much water a room shows comes from its own words (4775: "There is no clear water here though, only the occasional feet-deep
mudhole" is wet ground with a few mudholes, not open water). Flat marsh water never falls: no white streak lines along cell
edges between pools (the decisions: natural edges wander, no grid lines in terrain).

Owner: the bake session (bake, the water sheet, the ground shader's marsh). Ships with one release bake.

## Acceptance

- Marsh water reads shallow: lighter and greener than lake water, the ground seen through it, plants standing in it; no
  dark sheet to the horizon at eye level (2396).
- A marsh room's water share follows its words (open water, pools, mudholes, none); the reading and its source are listed
  per room for the developer.
- No waterfall or streak between marsh pools on flat land; pool edges wander, no square or stepped outlines.
- Lakes, rivers and the sea look the same as before (captures), unless the same cause is shown to make the dark square river
  stretches (FIX.262 item 2), which then go with it.

## Validation

Desktop: off-screen captures before/after of 4775, 2396, the marshes round Midgewater and the valley-range view; the map
tier's water and ground tests; space_dump/room_fingerprint unchanged where no water moves. One release bake by the
coordinator.

## Decisions and evidence

- FIX.262 items 1-3: the look predates 10-21 (comparison sheets: desktop storage/tmp/marsh/oc-*.jpg).
- The user's picture: 4775 Soggy Plains, white rectangle streaks over pale-blue sheets, dark pools beside them.
- The white streaks were the maze mist, not water (they stay with the water hidden): feat/93-maze-mist f2204a674, fainter and
  wandering (option b).
- The user, 2026-10-23, on the trials: the "room centric 'buttoned in' look". Causes found one by one (trials 4-8, desktop
  storage/tmp/marsh93, sheets ba<N>-*.jpg): a pool forced at each room's middle (removed); value noise on the grid's axes cut at
  a share, which drew straight-edged blocks a cell big (now three turned lattices over a warped ground, patches smaller than a
  room); the water's share stepping at each room's side (blended, share_field()); the gaps and channels between a marsh's rooms
  left full water (marsh.reach()); a lone pond in a marsh drawn as its cell's square (now a pool with a wandering shore).
- A pond in a marsh (a room of water no marsh's, named pond/pool/lake/mere/tarn/hole, touching no other room of water) is the one
  place the rest of the water changes: it keeps its water as a pool, its cell's corners the marsh's ground.
- Data check (trial 8, Midgewater, 122 rooms of water within 14 cells): no marsh room's cell over 0.8 water; only 4358 Muddy
  Stream, 4806 and 4383 Black Pond are (a stream, and rooms of water touching others, kept whole).

## Shipped-world check (2026-10-24, main d1161d94e, fix/262-grounds)

Landed in release 91fac2591/3e2300d1c. Off-screen captures of main's data/world (desktop storage/tmp/fix262g; main/ the shipped
views, main-nowater/ with --hide=water, sheets s-*.jpg against marsh93/c-b0 (before) and trial 8, ba-after2-*.jpg against
FIX.262 items 6/7's ground):
- 2396 (marsh, marsh-eyes): partly. The player's marsh is shallow and green, the ground seen through it, reeds standing in
  it; at eye level no dark sheet to the horizon, only a dark band at the far edge. The dark sheet with square stepped edges
  north-east of it (rooms of water, kept whole) is unchanged.
- Midgewater 99667 far: met for the look (a green wetland, the mist faint and wandering); its outline against the meadow
  is still straight-sided from far (the rooms' blend loses its bend as cells shrink), the mist still traces cell rectangles.
- Midgewater close and 4775: not met. Broad flat green sheets with stepped edges (about 2 units, a fine point's square)
  are the water sheet, not the ground: with --hide=water the ground under them shows (before FIX.262 item 6 a flat
  grey-green, now the marsh's wet ground). So the hand-over's guess (the ground's marsh pools) was half the story: the
  ground's flat patches are gone with item 6, the water sheet's broad marsh water and its stepped edge stay. Next: the
  marsh water's share there (water.json `marsh`) and the water_reach edge (a wander over the fine points), a new item.
- Lakes, rivers, the sea: unchanged (lake-close, valley; the square lakes at 16477 as before).

- 2026-10-24, the user on the captures (https://claude.ai/artifact/NNwU7aqfAjhgomJn84EpGA): "Marshes look okayish. And yes, the square lakes are also strange." Next items: the square lakes (16477 and others: straight sides, square corners), the stepped dark marsh water sheets (Midgewater close, 4775), Midgewater's straight outline from far; wandering water edges in the water_reach shader first (client only), the share/mask only if that is not enough.

## Handoff / resume

Updated: 2026-10-24 (shipped-world check above)
Commit: feat/93-marsh c99607b4e (main merged in); landed in release 91fac2591/3e2300d1c
Implemented: bake/marsh.py (readings from the words, the share listed in water.json `marsh`, the patch noise, the share
blend, the reach past the rects, pond shores); the marsh mask in water_bake.py and the planes stage (planes_faces.py); the
reach's `marsh` flag (surface_io, world_surface, water_reaches: no slope running, no falls); the water_reach shader's marsh
colours (shallow, green, the ground seen through); world_capture --hide=water.
Validation: python 29 water tests OK; quick_gate water_sheet, water_depth, waterfront, reach_preload, ground_edges, waterfalls:
9 of 9, 43 python modules (desktop, shipped data/world). Trial release bakes 4-8 exit 0, verify ok; captures 4775, 2396 (top
and eyes), Midgewater (far, close), valley range, lake close, shore: lakes, rivers and the valley unchanged.
Next action: the user's look at the captures above; the broad marsh water with stepped edges (Midgewater close, 4775) as a new item.
Blockers / unverified: the broad flat green areas left in close views (Midgewater close, Soggy's north-west) are not the
water (none in the data there); suspected the ground shader's own marsh pools (world_terrain.gdshader `marsh_ground`, 70% water
colour past a sharp noise step), untested. FIX.262 items 1-3 close with this.
Proposed TODO / changelog text: see the hand-over message.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Marsh water is still deep, dark open water: the figure swims waist-deep in 4358 and 4383. Pool edges are straight and stepped along the cells (4358 overview and close, 4383 close; the lower-left pond in the 4775 overview is rectangular). The marsh ground shows square cell patches in every overview. White ribbons and vertical white sheets hang over the marsh (4775 play-north, 4383 play-north and overview).

Look at: 4358 and 4383 close: shallow green wetland with water in wandering patches, no straight or stepped pool edges, no swimming depth. 4775/4383 overview: the square cell patchwork of the marsh ground and the white ribbons or sheets west of the cliff. Also the flat grey square plate under the manor in the 4775 and 4358 overviews.

Pictures:
- <storage>/tmp/shots-1128a/FEAT.93/4775-play-north.png
- <storage>/tmp/shots-1128a/FEAT.93/4775-play-south.png
- <storage>/tmp/shots-1128a/FEAT.93/4775-overview.png
- <storage>/tmp/shots-1128a/FEAT.93/4775-close.png
- <storage>/tmp/shots-1128a/FEAT.93/4358-play-north.png
- <storage>/tmp/shots-1128a/FEAT.93/4358-play-south.png
- <storage>/tmp/shots-1128a/FEAT.93/4358-overview.png
- <storage>/tmp/shots-1128a/FEAT.93/4358-close.png
- <storage>/tmp/shots-1128a/FEAT.93/4383-play-north.png
- <storage>/tmp/shots-1128a/FEAT.93/4383-play-south.png
- <storage>/tmp/shots-1128a/FEAT.93/4383-overview.png
- <storage>/tmp/shots-1128a/FEAT.93/4383-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Landed in release 91fac2591/3e2300d1c; re-verified 2026-11-28 (74c035f2f): marsh water still deep and dark, pool edges stepped, square ground patches, white ribbons over marsh. Whole room not met. Owner: water/marsh (bake). Table: docs/tasks/triage-stale-1130.md.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
