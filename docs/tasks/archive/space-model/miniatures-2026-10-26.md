# Miniatures: how they work, what breaks, and a narrower concept (study, 2026-10-26)

Status: proposal for discussion with the user. No code or data changed. Evidence: main e4d4eb9d5, the census probe
`tools/miniature_census_probe.gd` (run on the desktop, output `storage/tmp/miniatures-study/census.jsonl`), the task records,
and two Fable 5.1 advisory reads (height model; concepts), weighed below.

The user, 2026-10-26: "Miniatures present a lot of issues. Char position (sinking or floating instead), things get drawn in
an incorrect way, some got distorted [...] It may be placed over 2x2 or 3x3 rooms at times and in mountains this might be
quite bumpy [...] Instances in general seem to work way better [...] maybe some pre-rendered cool 'icon' would also be enough?"

## 1. How it works today, and the problems

**Choice.** `LayoutPlacement.place()` grows a rectangle of free cells from the anchor's side and keeps the largest scale
(at most 1). A scale of 0.25 or more is a miniature, stretched up to 2x along its longer side. A building of at most 6 rooms
with no free cell is a miniature inside the anchor room, at 0.2 or more. A delving or a place behind a door whose rooms fit
at full size in 2x2 cells is a miniature at scale 1. A hand's `display` wins. So today the miniature is the **default**
for anything the fit can hold, and the instance is the fallback.

**Placement.** `MapLayout.realise()` turns each room into a rectangle of the outer frame. Heights, x and z are all multiplied
by the scale, so at 0.25 a storey is 1.15 units high and at 0.5 it is 2.3.

**Height: seven owners in sequence.** These are read in the code, not taken from memory:

| # | Owner | What it decides |
|---|---|---|
| 1 | bake `world_bake.py laid()` | every texel of the footprint's cells at one level, re-seated past `SEAT_LIMIT` 4.6 |
| 2 | bake `surface_plates.py miniature_terraces()` | a flat plate under the rooms at the median of their floors, from a snapshot of the client layout taken at bake time |
| 3 | bake planes stage, `FOOTPRINT_CELLS` | a soft hold that yields to rooms, side facts and walls |
| 4 | layout `place()` | `level.land` = the mean of the claimed cells |
| 5 | layout `settle_on_land()` (MAPEDIT.120-124) | `level.land` = the median of the drawn land under today's rooms |
| 6 | `GroundHeight` | a held room's floor is the land; a lifted room (more than 0.25 off) lays its own floor; a built room lays a plate |
| 7 | client `LocalSpaceRoot.seated_space()` / walker `on_drawn_ground()` | re-tests the seat; the body stands on whatever is drawn under it |

The rooms' floors (`_floors`, from the layout) and the ground the body is put on (the bake's land) come from two sources.
They agree only when the bake's snapshot and today's layout match. Any later change between bake and load breaks the
agreement: a scale, a stretch, a hand move, a re-fit, or a room that is now lifted. Rooms of steep country also have a
`relief_scale` of their own (`ReliefScale`), and `in_room()` divides heights by it. That is a third vertical scale besides
the land's and the miniature's.

**The census.** The probe counts 473 miniatures:

- 137 are nested inside instances (cities: Bree 15, the Grey Havens 14, Rivendell 9, Tharbad 7). They stand on flat
  instance floors and never meet the land.
- 336 are outdoors in the world. Of these:

| | count |
|---|---|
| chosen by: fit / a small building inside its anchor room / in place at scale 1 / hand | 121 / 113 / 71 / 31 |
| scale 1 (full size, really rooms drawn in place) / 0.5 / 0.25 or less | 153 / 120 / 57 |
| footprint 1 cell / 2-4 cells / 6-25 cells | 265 / 61 / 10 |
| land over the footprint varies by more than 2 units / more than a storey (4.6) / more than 9 | 88 / 35 / 10 |
| of those over a storey: 1-cell / 2-4-cell / big footprints | 21 / 11 / 3 |
| with rooms lifted off the miniature's ground (upper storeys, lofts, perches) | 60 |
| more than 3 rooms | 51 |
| standing on the land (no cellar) | 267 |

The worst reliefs are Alley (15 cells, 36 units), A Steep Slope (9 cells, 34), Chieftain's Lodge (2 cells, 27), Strange
Cave (17), An Abandoned Mountain Cabin (15) and Inside a Small House (13).

**Body against floor, after last night's fixes.** In the 267 miniatures standing on the land, 327 rooms are held by the land.
Only 4 miniatures still have a held room whose floor is off the land at its middle by more than 0.25:

- Below the Cliff Wall: +2.84
- Log Jam in the Anduin: +1.51
- Sloping Cave: +0.80
- The East Gate of Moria: -0.28

In 15 miniatures the land inside one room's own rectangle varies by more than 1 unit. That is the drawn ground tilting under
a small room.

So MAPEDIT.120-124 fixed the scalar seat. What is left:

- the land and the plates inside the footprint: FEAT.73 counted 114 rooms in 80 miniatures with land drawn over them, and
  not all of it is gone;
- footprints on relief;
- the small scales.

**The failure kinds in the records.** About 70 records are really about a miniature defect. In 270 commits the fixes
touched about 25 code and data owners. The top owners are local_space_root.gd, map_room_view.gd, map_layout.gd,
map_window.gd, world_bake.py and spaces.json.

| Kind | Records | Open or needs verification |
|---|---|---|
| A. body sinks or floats | 4 | 2 |
| B. floors, storeys, ways up and down | 9 | 7 |
| C. the seat against the terrain (land through, pads, cliffs) | 9 | 9 |
| D. scale, stretch, squeeze | 3 | 3 |
| E. placement, footprint, hand moves | 16 | 10 |
| F. walking in and out, picking, camera | 16 | 15 (12 of them are the "ways in as Portals" batch) |
| G. drawn wrong (lids, walls, models, discovery) | 12 | 6 |
| H. the wrong display (should have been an instance) | 19 | 3 (16 were fixed by turning places into instances) |

Some fixes were lost or chained:

- The patches of MAPEDIT.27 and MAPEDIT.30 never reached main (FEAT.73 R5).
- MAPEDIT.14 led to FIX.103, which led to FIX.179 (lids).
- The display rule was rewritten twice (FEAT.92, FIX.249).

Kind H is telling: the commonest fix has been "make it an instance by hand". About 25 records were closed by hand entries,
and about 15 by rule changes.

## 2. Are the problems solvable in an easy, systematic, non-conflicting way?

**The body's height and the floors: yes, but not easily.** The systematic fix is FEAT.73's "one seat". Each standing
miniature gets one stored plinth, made of an outline and one seat height. The bake writes it and holds the land inside it
at exactly that height. The client reads it and nothing else. Room floors are the seat plus storey bands at the
miniature's scale. Owners 1-5 and 7 then collapse into one, and floor, body and ways agree by construction. The cost is
FEAT.73's four packages, through the bake's planes stage (room_planes.py and planes_faces.py), plus the client reads.

**Big footprints on steep land: not solvable without a visible compromise.** Rooms are flat rectangles, so a flat seat on
a slope must be cut into the hill on one side and raised on the other. These are the heights involved (cell = 16 units):

| Footprint | Fall at 4.6 per cell | Fall at 9 per cell | Cut and plinth each side, seat in the middle |
|---|---|---|---|
| 1x1 | 4.6 | 9 | 2.3 / 4.5 |
| 2x2 | 9.2 | 18 | 4.6 / 9 (1-2 storeys) |
| 3x3 | 13.8 | 27 | 6.9 / 13.5 (1.5-3 storeys) |

Three ways round it, none of them free:

- A tilt of at most 0.06 absorbs under 3 units, and it breaks flat rooms.
- A stepped seat (one plinth per row of rooms, a stair between) keeps the body right. It is new machinery and a new kind of
  miniature drawing.
- The census puts 35 outdoor miniatures over a storey of relief and 10 over two. Each of them will look like a cut or a
  pedestal whatever the code does.

**Small scales: not solvable, by nature.** At 0.25 a storey is 1.15 units and a figure is a quarter size. Walls, doors,
lids and stairs all have to read at that size, and everyone in the room has to stay readable. 146 outdoor miniatures are
under 0.5. Kinds D and G (squeezed fences, lids, unstretching bodies, lamps) live here. Code can make these consistent,
but it cannot make them look and play like rooms.

**Code health.** Keeping today's concept means keeping a third kind of room. It is not world and not instance: it has its
own vertical scale, lifts, held and plated floors, and seat logic, and that logic crosses the bake, the layout, the ground,
the view and the walker. Even with one seat, every new feature has to ask "and inside a miniature?". That question is
where the 25 owners came from.

## 3. A narrower concept

The two advisory reads and the census point the same way. The miniature as a general fallback should go, and it should be
split by what each case really is.

**(i) Full size in place: just rooms.** Rooms that fit at scale 1 are drawn at full size where they are and walked in
place. These are the "in place" and "fit 1.0" cases, 125 of them on one band. They should be treated like any room of the
world: the bake plates and terraces them as it does every room. No miniature seat, no scale, no lift. This is what the
standing rule "a small place at full size is drawn in place" already says. The 19 of them on steep land are ordinary bake
terrace work, not miniature work.

**(ii) Everything scaled down: an Instance with an outdoor shell.** This covers 211 places:

- 118 small buildings inside their anchor room;
- 93 places on cells of their own.

Outside, a model stands on the footprint. It is chosen by kind (hut, house, cave mouth, camp, ruin, tower; `PortalIcon`
already builds most of these) or is a hand `model` for a named place. This is the "cool icon". Under it the bake lays a
small pad: the portal caves' mouth rule, made general (FEAT.73 decision 4). Inside, the place is an instance at full
scale with flat floors and the instance surround round it. Entering works as a portal's does. A short walk up to the
shell's door, then the cut, would keep the feel of walking in.

**(iii) True miniatures: by hand only.** Keep `display: miniature` as a hand choice where it really adds something. That
is a small, flat, one-band place of two or three rooms that reads well at 0.5 or more. Strict thresholds (1 cell, relief
2 or less, scale 0.5 or more, no lifted rooms, at most 3 rooms) leave only 6 such places among today's 336. That count
says the automatic miniature is almost never in the regime where it works. With few miniatures, FEAT.73's plinth becomes
a small change, and the stepped seat is never needed.

Hand miniatures kept as such (display miniature by hand; the own-cell rule of FEAT.119 never touches a hand space):
- space:a-steep-slope (MAPEDIT.127, FEAT.118 P1: land rooms of the bake);
- (was) space:slopes-of-caradhras, one room, 119159 Slopes of Caradhras in its own cell (376,-143). It was a miniature only
  because as a plain room it tipped the map-wide height solve (the Arda warp was fitted to hand-moved rooms). With FIX.303
  landed it is a plain room of the MAPEDIT.140 piece again (the user, 2026-10-28: "Plain world room").

**Why not a pre-rendered icon or diorama (impostor images baked from the real rooms)?** A model per kind gives the same
reading. A diorama would add a bake stage and stored images, would never match the live weather, light or palette, and
goes stale with every layout change. A named place that deserves individuality already gets a hand `model`. So the
answer to "would an icon be enough?" is yes, as a 3D shell on the footprint, not as a pre-rendered picture.

### What each option leaves unsolved

| | Keep today's miniatures and do FEAT.73 | The split (i)/(ii)/(iii), recommended |
|---|---|---|
| body sinks or floats (A) | fixed by construction after P1-P3 | gone for (ii); (i) is ordinary rooms; (iii) gets a small plinth |
| floors and ways between storeys (B) | still at a scale of 1.15-2.3 units a storey | full scale inside instances |
| seat against terrain (C) | 35 places on relief stay cuts or pedestals | a pad under a shell; (i) gets the normal room terraces |
| distortion (D) | stays (scales of 0.25, stretch 2) | gone; a shell is a model at its own scale |
| placement (E) | unchanged | fewer footprints to fit; a shell needs one cell or a corner of a room |
| walking (F) | walked through doors | (ii) loses the visible walk between rooms and the body seen from outside; a jump or a short walk to the door |
| drawn wrong (G) | lids, caps and masses stay | instance code, already proven on the big places |
| everyone in the room in view | strained at 0.25 | holds: full scale inside |
| discovery | footprints have to be fogged | a shell is one fogged object |
| bake | four packages through the planes stage | the pads rule plus taking the scaled footprints out |

What the split loses, honestly:

- Seeing into a hut from the field, and the hut's mobs from outside. A shell could show who is inside as a marker; that
  would be a new decision.
- The look of a village or camp as many small houses on the land. For the hand sub-zones this is a real loss: Alley, A
  Steep Slope, the Dunlending Settlement, the camps, Hobbiton's square, the Moria gate. 24 hand-made places would become
  instances, and each needs the user's eye: shell, instance, or kept as a hand miniature.
- The instance surround today rebuilds land, rock and sea, not the neighbouring rooms. A village's instance would sit in
  empty meadow until the surround also draws the neighbours' shells.

## Proposed steps, if the user agrees (each its own session)

1. **Decide the thresholds and the hand list.** The user picks:
   - the rule for (i): full size, one band;
   - the rule for (iii): hand only, or an automatic narrow rule;
   - the fate of the 24 hand places. This study gives the lists.
2. **Display rule.** In `place()`, anything that fits only below scale 1 becomes a portal with a shell by kind. Hand
   `display` still wins. Before landing, rerun the census and capture typical places.
3. **The bake's pads.** One pad per shell, the portal caves' mouth rule made general. The scaled footprints leave the
   bake's terraces.
4. **Shell kinds and the surround.** Add the missing shell kinds (camp, ruin, slope perch). Teach the instance surround
   to stand the neighbours' shells.
5. **Shrink the code.** Once no rule-made miniature is left below scale 1, remove what served only those:
   `settle_on_land()`, lifted-room floors, `seated_space()`, the miniature's own vertical scale, and most of FEAT.73.
   FEAT.73 reduces to the plinth for the few hand miniatures.

## Addendum: the square blocks in A Steep Slope, and whether miniatures get the land's terrain rules

The user, 2026-10-26, on the trial's picture of 8175 in A Steep Slope (MAPEDIT.50, a hand miniature of 22 rooms at
0.43 over 3x3 cells): "This square blocks on the right are not good. We need to apply the same terrain rules we have to
the miniatures [...] I also cannot see if the character is floating or sinking."

**What the blocks are (read in code and in the census).** The land under A Steep Slope rises 34 units across its
footprint. 16 of its rooms are held by the land. 6 rooms stand more than 0.25 off the miniature's one seat (hand
elevations), so they are "lifted". Since MAPEDIT.121-122 a lifted room lays its own floor (`GroundHeight.land_under_lift()`):
a client-built plate with straight sides, at its height over the land.

The bake knows the miniature as one seat. Only the rooms at that seat become land with the land's terrain rules
(wandering edges, faces, barriers, banks). Every room off the seat is a box drawn by the room view. Inside a held room the
land also tilts by up to 3.1 units, which is a lot at 0.43 scale. The census measures the body against the floor at the
held rooms' middles and finds them on it (0.0 off). It cannot tell what the eye sees on that tilt; an eye-level capture
with the body would.

**Can a miniature get the same terrain rules?** That depends on whether its rooms overlap in plan:

- *Rooms side by side, each at its own height.* This is A Steep Slope's case: every room is at MMapper's relative
  position on storey 0, none sharing a spot. The bake could treat each realised room as a room of its own, at its own
  height. That means a node per room in room_planes.py instead of one seat for the whole miniature (FEAT.73 P1
  generalised: the "stepped seat"). Faces, edges and barriers between the rooms then come from the same stage as
  everywhere else, and the client lays no plates.
  - Cost: the bake's planes stage has to accept rooms at miniature scale. Rectangles of 0.25-0.5 cells (4-8 units) are
    finer than the stage's cell-based rules expect, and a full-size face between two 0.43 rooms can swamp them.
  - It also makes the bake depend on the layout's realised rectangles and heights, so every hand move of such a
    miniature needs a rebake.
- *Rooms stacked over each other* (a loft over a room, a storey over the entrance). A heightfield holds one ground per
  point, so these can never be land. They stay plates or decks drawn by the client, under any concept.

**Under the recommended split:**

- **(i) Full-size rooms in place.** These are ordinary rooms of the world, so they get the land's terrain rules with no
  new code. This is the cheapest way to "the same rules".
- **(ii) Instances with a shell.** Inside, the rooms have flat instance floors, so the land's rules are not needed. The
  instance surround draws the land around them. Outside, only the shell's pad meets the land, and the pad's edge must
  follow the land's rules (a wandering edge, a skirt or a face, never a square step). That is FEAT.73 P2's edge work, on
  one small pad per place instead of on whole footprints.
- **(iii) Hand miniatures such as A Steep Slope.** These get the land's rules only through the per-room stepped seat in
  the bake (above), and only for rooms that do not overlap. That is the expensive part. The recommendation is to spend it
  only if the user wants to keep such places as miniatures.

For A Steep Slope itself there are three choices:

- keep it a miniature and pay for the stepped seat;
- make it an instance with a shell (a slope trail model);
- spread it at full size over more cells as ordinary rooms. Its 22 rooms do not fit 9 cells at full size, so this needs
  free cells around it.

## Addendum 2: A Steep Slope on two levels with cliff drops (the user's preferred look)

The user, 2026-10-26, on 8175: "We should also not overuse the boulder wall. For example, we could place this western
branch, where the exit into the goblin cave is, just a layer below the upper branch and use cliff drops. This will also
look much better. Not sure how the miniatures handle this indeed."

**Today the code cannot draw that.** A miniature is one seat. Only the rooms at the seat are land. A room on another
level is a box drawn by the client, and that box is the square block. The closed sides between rooms on the seat get the
barrier the land draws on closed sides, which here is the boulder wall. So two levels would make one of them boxes.
Cliff drops come only from the bake's planes stage: faces where a closed side separates rooms at different heights, as in
the clefts and ledges of FEAT.91 package 9. That stage never sees a miniature's rooms one by one.

**The stepped seat is exactly that look.** It means the miniature's rooms become rooms of the bake, each at its own
floor:

- the western branch (to the goblin cave's exit) one level lower;
- the upper branch above it;
- a cliff face on the closed sides between the two levels, and the land's barrier rule ("one barrier per edge") instead
  of walls everywhere;
- a climb or a slope where an open way crosses between the levels.

The client then lays no plates, and the body stands on the baked floor, which by construction is the floor drawn.

What it takes:

1. The bake's planes stage (room_planes.py, planes_faces.py) takes a realised room of an open-ground miniature as a room
   node: its rectangle, its floor, and its sides' facts.
2. The client reads those rooms' floors from the bake as it does for world rooms (`fine_floor()` stops returning NAN for
   them). `settle_on_land()`, the lifted-room plates and the seat median are not needed for them.
3. A hand entry gives each branch its level, much as the hand elevations do now, but read by the bake.
4. One decision is the size of a drop between levels. A full storey (4.6) drawn beside rooms at 0.43 scale reads as two
   storeys. The drop at the miniature's scale (about 2) reads as one storey to the figures in it.

Cost: one package through the planes stage. It is close to FEAT.73 P1 but per room, not per seat, plus the client reads.
Rooms that stand over another room in plan (the perches: a tree top over its foot) stay outside this. They can never be
land.

**This refines the recommended split by the nature of the place, not its size:**

- **Built or dug places** (houses, huts, caves, inns, towers: 133 scaled places all built, 30 mixed) become instances
  with a shell, as in section 3.
- **Open ground squeezed into fewer cells** (paths, slopes, glades, camps, burned or dense forest: about 48 scaled places
  all of open ground) become land rooms of the bake at their own heights, with the land's own terrain rules: faces, cliff
  drops, wandering edges, barriers once per edge. A Steep Slope, the Burned Forest, Intertwined Paths and the camps
  belong here. This is the user's "apply the same terrain rules to the miniatures".
- **Perches** (a tree top or a ledge over its foot, 28 of the 48) are stacked, so they cannot be land. They are
  drawn as a model of the tree or rock, with the way up, the rule perches already have.
- **Full-size places in place** are ordinary rooms, as before.

With this refinement no miniature is left with a seat of its own. Part of FEAT.73 (the per-room nodes) is kept and
retargeted, and the rest goes. The open-ground places still sit at a smaller scale than the land around them, but their
ground is the land's. Their small scale is then only a question of how their props and figures are drawn.

Not done in this study: before/after captures of typical good and bad places (offered), and a count of land drawn over
built plates inside footprints today.

## The user's decisions, 2026-10-26

- **Direction:** open ground is drawn as land rooms of the bake at their own heights ("I guess yes"). Filed as FEAT.118.
  A Steep Slope comes first, on three or four levels, its highest rooms on the unused peak to the north (MAPEDIT.127).
- **Drop between levels:** a storey at the miniature's scale.
- **Built places stay as they are; no blanket rule for them.** The user, on houses and caves: "if thats a house -
  sometims a house fits well into the terrain. Walls, extrance with door, roof from the outside etc. If thats some cave,
  usually instance is better. But there is no generic rule." They are decided per place in map review. This replaces
  section 3's (ii) as a rule, which therefore does not apply to the 24 hand-made places.
- **Entering a built place through an outdoor model:** walk to the door, then cut.
- **Widened, later the same day:** FEAT.118 covers every outdoor miniature room that does not stand over another room,
  built or open. The work is in packages: P1 open ground (A Steep Slope first), P2 every unstacked room, P3 retire the seat
  code. FEAT.73's seat plan is superseded. The census runs nightly as `tests/miniature_census_smoke.gd`, with today's
  numbers as ceilings.

## Addendum 3: miniatures that stand on their own cells (the user, 2026-10-26, at 103125)

The user, at 103125 Dugout Room in the Brambles: "fits perfectly into the map. Why was it a miniature in the first place?"

**Why (read on main d71fbf52c).**
- `space:bramble-tunnel` holds two rooms: 103124 Bramble Tunnel and 103125.
- The `enclosed` rule found it: a place the world reaches only through one door (from 15810), with one room dug.
- `place()` sends a place behind a door to an instance. Its rule for that case then makes it "a miniature at 1, walked in
  place", because its rooms fit at full size within 2x2 cells (`display_by: in place`).
- So it is drawn at scale 1, on its two MMapper cells, with nothing moved. It is still a space: it has a seat, a footprint,
  and every miniature code path.
- Nothing in the rule asks whether the space is needed at all, that is, whether its rooms already stand at their own cells.

**How many.** 67 of the 336 outdoor miniatures have every room at its own MMapper cell, at full size, on one band:
- 48 caves of one or two rooms;
- 2 mines or tunnels;
- 16 built places: houses, huts, an inn, a tavern, and the Fields of Scary;
- A Lonely Hill.

FEAT.119 lists each with its rooms.

Most of them are `in place`; 11 come from the fit, at scale 1. They gain nothing from being a space except what a world room
can carry itself: a cave's look or a house's walls and roof. Each costs the seat, the footprint and the discovery fog of a
space.

**Proposal.** Such a place is no space at all. Its rooms stay rooms of the world, and their own terrain draws them: a cave
room as a dug room under the hill, a house room as a built room. The rule in `place()` (or in `SpaceRules`) leaves the
place out where every member sits at its own cell at scale 1 on one band. A hand can still keep one as a space. Filed as
FEAT.119, the user's go of 2026-10-26. Still to decide with the user: whether the 16 built places keep their roofed-house look
as world rooms, and whether a cave of one room still gets its mouth drawn.
