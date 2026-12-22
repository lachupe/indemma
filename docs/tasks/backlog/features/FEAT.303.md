---
id: "FEAT.303"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FEAT.303 — Active area: one defined place in a room for figures, mobs and loot; placement rules and forest density rebuilt round it

Type: task (a short code read first; then the build)
Area: rooms/placement
Depends on: FEAT.294 (the dial's value); comes BEFORE FEAT.295
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "i think this is the moment we define 'playable area' and redefine placement rules. We need an area in a
room, where player, mobs, loot, corpses etc can stand - active area. It may be small, may be big. In fact it has to be always
the same relative size. Relative to player. ... We need to define where it is placed itself, how zoom and scaling works with
it. Previous placement rules were not allowed to stand on this area, right? So now, given scaling and zooming the area may be
smaller. Forests actually cover the whole room, so trees should be placed not as sparsingly as before. Probably not as dense as
in mirkwood though. This should be a value defined by the forest and the zone i think."

Why now: FEAT.294's spike found that near Bree a forest room carries only about two trees of its own, because most
candidate points are rejected. Today there is no single playable area in the code; three separate rules add up to one and
together empty the room: a walkable cross from the middle to the exits kept clear to 2.5 units (`TerrainFacts.CLEARANCE`,
`TerrainDressing.fits()`), a weighting that plants thick along closed sides, thin in the middle (0.12) and near zero round
exits (`border_point`, `border_weight`, `BORDER_BAND 3.5`, `BORDER_GAP`), and for ground plants a 2.5-unit clearing round a
room's middle (`CLEAR_MIDDLE` in the cover plan). Spec of the effort: [distance-dial/spec.md](../../distance-dial/spec.md);
code facts: [code-facts.md](../../distance-dial/code-facts.md).

### Decided by the user (2026-11-16)
1. **Size outdoors: a disc 8 units across** ("Try 8"), fixed against the figure (1.7 units tall): it never changes with the
   room, the zoom or the dial.
2. **Place: it follows the road.** Default: the room's middle. In a room with a road or trail the disc sits on it. "There
   might be other rules to place it later, may be special for some very special rooms": so the place is ONE function with a
   per-room override, and new rules are added there.
3. **Indoors: about 90% of the room** ("full room might be too much, little space for some props"): the room's floor
   drawn in by 5% on each side; the rim is for props against the walls.

4. **The active area is not bald** (the user to the land cover session, 2026-11-16: "Yes, road, bones, some small props
   etc should be allowed."): the road surface runs through it; low ground detail stands in it, thinned (grass and heather
   tufts, stubble, small stones); small props may lie in it (bones and the like). It keeps clear of models and of anything
   taller than about 0.3 units, so figures, mobs and loot stay visible. The 0.3 is figure-scale and never on the dial. The
   ground under the area keeps its cover (texture, furrows, patches).

### What to build
**A. One definition.** `ActiveArea` in the shared layer (the bake and the game must agree): for a room it gives the area's
shape (outdoors a disc of radius 4 round the stand point; indoors the floor rectangle scaled to 0.9), the **stand point**
(middle; on the road where the room has one: the point of the road nearest the middle, or the crossing where roads meet;
an overlay field for a hand-set point), and the **ways**: a strip about 2 units wide from the area to each open exit
(along the road where the exit has one). Water rooms, rooms with a building, rooms with an entrance model: say in the
ticket what the stand point is for each (proposal: at the bank; before the door; before the mouth) and leave what is
unclear as "middle" with a note.

**B. Everyone who stands uses it.** The figure's place in the room, other players, mobs (`room_mobs`, `notable_mobs`), loot,
corpses and anything else that marks play stands inside the active area. Find where each is placed today and move it to
ask `ActiveArea`. A crowd too big for the disc spills along the ways before it spills into the trees.

**C. Placement rules rebuilt round it (the old ones deleted, not kept beside: principle 1).** Scenery may stand anywhere in
the room EXCEPT: the active area, the ways, roads, water, cliff feet, a building's yard and a miniature's kept-clear
ground. "Scenery" here means what is taller than about 0.3 units: low tufts, stubble, small stones and small lying
props may stand on the active area and the ways, thinned (decision 4). The walkable cross, the thin-middle weighting and `CLEAR_MIDDLE` go; the cover plan's middle clearing reads the
active area instead. Agreed with the land cover track (2026-11-16): this ticket's worker does NOT edit the cover files; it
leaves the shared `ActiveArea` as the hook and a note in FEAT.298, and that track replaces `CLEAR_MIDDLE` in `cover_plan.gd`
with a call to it (one keep/drop filter on candidate positions; the patch masks and their CPU twin are not affected, since
the clearing is applied after the mask).

**D. Forest density as a value.** Trees per room at full size is a stated number from the forest's kind and the zone
(the region patch and the room's vegetation already exist as inputs), not a by-product of rejections. First values, to be
tuned on pictures: light wood 6-8; ordinary forest (Chetwood, Combe) 12-16; deep forest (Mirkwood) 20 or more with its
closed canopy. A forest "covers the whole room": the trees spread over all free ground, not only along closed sides. The
border band stays only as a mild preference where a side is closed. If the asked number does not fit the free ground at
full size, place what fits and say how many in a debug count (no silent two-tree woods).

**E. With the dial (FEAT.294).** The active area is the near end of the dial: in the room the figure stands in it is fully
clear. In rooms further off, extra far ranks MAY stand on the active area and the ways, so that a wood seen from afar
reads closed; they shrink to nothing before the figure arrives (FEAT.294's grow term already does this for extra ranks:
give ranks standing on an active area a threshold high enough that they are gone by the time the figure is in the next
room). Roads never get trees at any distance; trails stay visible as thin lines. Zoomed far out in the figure's own room
the clearing may shrink but never closes over the figure.

Out of scope: trees between rooms (FEAT.295), buildings at 0.8 (FEAT.297; it will ask `ActiveArea` where the door's
forecourt is), free movement inside a room, combat positions beyond "inside the area".

## Acceptance

Rules, as tests on generated rooms:
- Every figure, mob, loot pile and corpse the game places stands inside the room's active area or, when the area is full,
  on a way.
- At the near value nothing taller than about 0.3 units stands on the active area or a way, and no scenery at all on a
  road or on water; low pieces on the active area are thinned against the ground beside it.
- The active area is the same size in world units in every outdoor room and at every zoom; indoors it is the floor scaled
  to 0.9.
- In a road room the stand point lies on the road.
- A forest room with free ground carries at least four fifths of its asked tree count (asked = the density value for its
  kind and zone); the count is a function of that value, not of the room's side layout.
- One owner: no other code keeps its own notion of a clear middle or a walkable cross (a check that forbids the old names
  across the tree).
By eye:
- Chetwood and Combe forest rooms near Bree read as woods you stand in: trees all round the clearing, a clear disc, a path
  to each exit. Mirkwood is visibly denser. A light wood is visibly lighter.
- A fight with six mobs fits the disc; nothing stands in a tree.

## Validation

- Step 0 (read, half an hour, recorded in this ticket): where figures, mobs, loot and corpses are placed today; every
  caller of `fits()`, `border_point`, `CLEARANCE`, `CLEAR_MIDDLE`; whether the bake reads any of them (props bake, cover
  plan). That list is the delete list.
- The rule tests. Pictures (off-screen, Light job): three forest rooms of different kinds, a road room, a field room, a
  mountain room, a town street, one indoor room, each in the high view and the third-person view, before and after, with
  mobs (`--theory-mobs`). Look at every picture, whole room.
- If the bake reads the rules (props, cover): iterate with `tools/preview_bake.sh` on the needed steps and one capture;
  run the checks once the pictures are right; the full bake is the package's.
- `tools/quick_gate.sh`, `tools/handover_check.sh`. NO SLOT is incomplete, never a pass.

## Decisions and evidence

### Step 0, the read (2026-11-16, Opus worker, branch feat/active-area)
**The bake reads none of it**: nothing under `bake/` or `src/shared` calls `fits()`, `border_point`/`border_weight`,
`stand_tall` or `TerrainFacts.CLEARANCE` (its only shared home is its declaration in `terrain_facts.gd`). The props bake
(`tools/props_bake.sh`, `bake_props.gd`) decides WHICH props a room has; WHERE they stand is decided at run time
(`PropSlots`). Sides (`bake/side_compose.py` has an unrelated `fits()`), cover (`bake/cover_*`) and the land keep their own
rules. `CLEAR_MIDDLE` is not in this tree nor on main (the land cover track's branch holds it). So this ticket touches no
bake input and needs no preview bake.

Who stands where today:
- The figure: `Walker.spot_in_room()`: `PLAYER_INSET` 3.0 in from the side it came by, moved onto the road (`road_aside()`),
  else the room's `spot:player` (`RoomLayout.resolve()`: the middle moved off the ways up and down; a hand may set it).
- Live crowd, other players, live mobs, their corpses: `RoomOccupants` (`room_occupants_floor.gd`): a lattice over the
  whole floor rectangle (`Walker.floor_rect()`, the cell or a bridge's deck) less `WALL_MARGIN`, seen from the figure.
  A dead mob lies where it stood (`forget_corpses()` per room).
- Theory mobs (`--theory-mobs`): `RoomMobs.plan()`: a lattice over the whole room off "lanes" 1.6 wide on the axes.
- Loot heap and herbs: `GroundItemsView.set_anchor()` at the room's centre (`Navigator`), 1.35 off it.

Callers (the delete list):
- `TerrainDressing.fits()` (the walkable cross: |x| and |z| less the reach >= 2.5): inside `terrain_dressing.gd`
  (`accent_draws`, `add`, `stand_tall`, `hang_webs`, cave pillars/rubble), `feature_dressing.gd` (`free_point`,
  `cluster`), `prop_slots.gd` (`usable`); through `add()`: every plant/strew/crag of every terrain, `DialRanks.extras`,
  `CanopyWood` (`stand_tall`), FeatureDressing. Tests: props_smoke (9), region_smoke (5), roads_smoke, editor_smoke,
  distance_dial_smoke, feature_dressing_smoke.
- `border_point`/`border_weight` (thin middle 0.12, BORDER_BAND 3.5, BORDER_GAP): `build_details` candidates, `scatter`,
  `edge_point`, `FeatureDressing.point_for`; test barrier_rocks_smoke.
- `TerrainFacts.CLEARANCE` as geometry: `PropSlots` (`tucked_slot`, `toward_slots`, `gap_slots`, `long_slots`,
  `water_slot`), `PropMiddle.slots`, `FeatureDressing` (overhang, arch), `RoomHedges.dress_hedge_foot`,
  `RoomBorders` foot pieces, `reed_beds`; tests hut_frontage, doors_smoke, terrain_facts_smoke, feature_dressing_smoke.
- `stand_tall`: a dark wood's trees and `CanopyWood` (their trunk against the cross).

Not part of the delete list: `MapRoof.CLEARANCE`, `RoomLamps.CLEARANCE`, `RoomWays.WAY_CLEARANCE`,
`RoomLayout.SPOT_CLEARANCE`, the occupants' `*_CLEARANCE` (other meanings of the word).

Verdict: one ticket (no bake), but the props' slot geometry (PropSlots) is built round the cross and moves with it.

### Build, 2026-11-16 (Opus worker, branch feat/active-area)
- **One definition**: `ActiveArea` (bake/rooms/active_area.gd: RADIUS 4, WAY_HALF 1 (ways 2 wide), INDOOR_SHARE 0.9,
  LOW 0.3, LOW_KEEP 0.35, CORE 2); the runtime's `RoomArea` (src/runtime/rooms/room_area.gd) makes one per built room and
  keeps it on the room. Built interior = terrain INDOORS and indoor; caves, natural places under rock and streets keep the
  disc (their pillars, stalagmites and props stand round it).
- **Stand points** (`RoomArea.stand_of()`, the one place for new rules): a hand's `spot:player` (the overlay's existing
  per-room place, no new field); else the road point nearest the middle within the disc (where roads meet, the crossing);
  else the middle. Water rooms, rooms with a building, rooms with an entrance model: the middle for now (open: a bank's
  stand point; FEAT.297 asks for a door's forecourt).
- **Ways**: a strip 2 units wide (WAY_HALF 1) from the stand point to each side a way leaves by, ending at that side's
  crossing (`RoomFacts.side_facts()` toward); roads are kept off separately as before.
- **Who stands there**: theory mobs (`RoomMobs.plan()`: area spots first, a crowd too big spills onto the ways, never
  elsewhere; the old LANE axis rule deleted); the live crowd, other players and their corpses (`RoomOccupantsFloor`:
  spots only on the area or a way, area spots first); the figure walking in by a side (`Walker.spot_in_room()`, held
  0.6 inside the disc); the loot heap and herbs (anchored at the stand point, 1.35-2.6 round it).
- **Placement rules**: `TerrainDressing.fits(area, ...)`: off the area and the ways; a tree's crown may reach over the
  disc's rim by half its reach and over a way (trunk off it); a piece no taller than LOW may stand on them, thinned to
  LOW_KEEP by its point. Deleted: the walkable cross (`TerrainFacts.CLEARANCE`), the thin-middle weighting
  (`border_point`, `border_weight`, BORDER_BAND, BORDER_GAP). Kept as a mild preference: `closed_lean()` (weight 0.6 far
  from a closed side, 1 within 3.5 of it). PropSlots/PropMiddle/FeatureDressing/hedge and border foot pieces/barrier
  rocks/reed beds read ActiveArea in place of the cross. `tests/test_active_area_names.py` forbids the old names
  (CLEAR_MIDDLE exempt in the cover track's own files only).
- **Density** (`ForestStand`, data/render/forest_density.json): light 6-8 (spacing 0.75 of the summed crowns), ordinary
  12-16 (0.6), deep 20-24 (0.5); deep: Old Forest, Fangorn, rooms named Mirkwood, Old Forest or Fangorn (canopy-region rooms are dark woods and keep
  their own planting); light: Rohan, Barrow-downs, Dunland, Angmar, Isengard, Misty Mountains, a wood's edge (2 or fewer
  forest rooms of 8 round it) and rooms named light/sparse/thin/copse/edge/glade/clearing...; else ordinary. Points over
  the whole room (reach 7.4), drawn again after a rejection, up to 14 draws a tree; asked and stood kept on the room
  (`forest_asked`, `forest_stood`).
- **Dial**: an extra rank whose start is at least `area_start` 0.3 (distance_dial.json: shown only from 40 units off) may
  stand on the area and the ways but not the core (radius 2); roads never.
- Indoors (decided while building): a built interior's furniture keeps its own slots (PropSlots.usable() skips the area
  there): the area is 90% of the floor and its rule would have pushed every table and counter to the rim (props_smoke's
  cellar lost its shackles, a tavern its tables). People indoors use the 90% area. Open for the user: furniture to the rim?
- Crowd spill: the area first, then wholly on a way, then (theory mobs only) the rest of the room; the live crowd keeps to
  the area and the ways, its own overflow rows beyond them. Six of a fight fit the disc (tests/active_area_smoke.gd).
- Tree counts, own trees of the room (before = origin/feat/distance-dial 58e94d5ef, after = this branch), instances and
  triangles of the room's dressing batches incl. the dial's extra ranks:
  117742 Winding Forest Trail (Bree, ordinary) 5 -> 13, instances 120 -> 174, triangles 406k -> 548k;
  21587 Golden Wood (Lorien, ordinary) 11 -> 13, 123 -> 174, 424k -> 582k;
  9819 Inside Mirkwood (no region in the overlay, deep by name) 2 -> 20, 82 -> 193, 272k -> 554k;
  3185 The Old Forest (deep) 1 -> 21, 74 -> 210, 213k -> 241k; 3132 Outskirts of the Old Forest (light) 4 -> 7;
  117098 road, 377 field, 7649 hills: no trees; instances 34 -> 22, 118 -> 120, 38 -> 71.
- Pictures: storage/active-area/raw-before, raw-after2 (18 each: 117742, 21587, 9819, 3185, 117098, 377, 7649, 117081,
  117079 at pitch 0.8 size 21 and 0.27 size 36, --theory-mobs), side by side in storage/active-area/cmp.
- Hills and mountains: the same rule (their rocks keep off the area and ways, low stones thinned on it); no own density
  value yet (open).

- The two-trees finding: FEAT.294's record (spike, 2026-11-16): 79 forest rooms in view carried 144 trees.
- Room arithmetic for the first density values: a 16-unit room is 256 square units; an 8-unit disc is about 50, four ways
  about 30; some 170 remain, enough for 12-16 full-size trees at about 3 units apart.
- More trees per room raises the load: report instances and triangles before and after (FEAT.300 holds the budget).
- Open, decide while building and record here: the ways' width; stand points for water, building and entrance rooms; how a
  crowd spills; the density numbers per region; whether hills and mountains get the same treatment for rocks and scree
  (proposed yes, same rule, own density value).

## Handoff / resume

Updated: 2026-11-16 CET
Commit: see the branch feat/active-area (stage gate line)
Implemented: parts A-E (ActiveArea, RoomArea, ForestStand, the old clearances deleted, consumers moved)
Validation: tests/active_area_smoke.gd, tests/test_active_area_names.py, the touched smokes, quick_gate, pictures above
Next action: land; the land cover track replaces CLEAR_MIDDLE with ActiveArea (FEAT.298)
Blockers / unverified: indoor furniture vs the 90% area (open for the user); Lorien's low view is crowded by the next
rooms' crowns in front of the camera; Mirkwood's rooms named "Inside Mirkwood" have no region in the overlay (so no dark
wood) - a region finding outside this ticket; editor_smoke (parked) fails on its chest and Entrance Hall, not checked here
