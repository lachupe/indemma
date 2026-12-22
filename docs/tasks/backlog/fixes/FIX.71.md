---
id: "FIX.71"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.71"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1798-1812"
closed: "2026-11-02"
---

# FIX.71 Atop the City Wall (1710) drawn as a lone walled box on bare land, not on top of the city

## Current triage

Town wall upper room geometry/presentation residual; link structural up-is-up work.

Evidence: ["TODO.md:1798 (live snapshot 2026-10-12)"]

## Night havens pass (2026-10-15, mume-da/night-havens): the wall walk, diagnosed

What is drawn (headless and an off-screen capture, /home/aza/mume/storage/captures-2026-10-15/night-havens/off-screen-atopwall.png):
Atop the City Wall (1710) stands in the Grey Havens' frame on storey 1 straight over Rampart Road (1611, 47,-82), the
town drawn under it (the 2026-10-04 fix holds: upper_storey_town_smoke green). It is drawn as a box: dressed elven
stone walls of full height on all four sides, a row of stakes for its barricade, floating a storey over the street
with nothing under its floor.

Cause, in the code: 1710 is CITY, open sky (no sun flag, no hand entry), with one way, down. Each side with no way
out gets MapPresentation.local_boundary()'s closed kind for a CITY room, "stone" (tools/found_gd/rooms/map_presentation.gd, the
`elif not opening:` branch), built full height by RoomSides. Nothing states a lower piece: the coarse kinds are stone,
rock, hedge, none (OverlaySchema.BOUNDARY_KINDS) and the finer side kinds (SIDE_KINDS) have no parapet (ruin_wall low
would draw a broken ruin). RoomPlinths.terrace_gap() puts a slab under an open room only where a building stands
under it; Rampart Road is a street, so the walk floats. And the room stands over the road, not on the wall: MMapper
has it at the road's cell one storey up (its words: the road "stops here against the great city wall to the south",
"a circular staircase rises up to a tower on top of the city wall").

The same case elsewhere (a probe tonight: open CITY rooms a storey over a room of their frame whose words name a
city wall, battlements or rampart): the Watchtower (1703, over Valinor Street 1642), Atop the City Wall (1710), On
the Battlements (3779, Minas Brethil, over 3764), and in a stack On Top of the City Wall (1750, over the Post Office,
which has its slab). 18144 Balcony over the River (a walkway, Rivendell) is not a wall top.

Options:
- (a) **recommended**: a side kind `parapet` (a low crenellated wall of the town's stone, about waist high, the
  barricade's "holes the elves could aim through" as its crenels) in SIDE_KINDS, drawn by RoomBands over stone, and
  a rule giving it to the closed sides of an open CITY room that stands a storey over an open room of its frame
  (the four rooms above); its floor carried down to the street by the wall's own masonry (RoomPlinths' slab, extended
  from "a building under it" to "a wall-top room": the stone mass of the wall). Code in tools/found_gd/rooms/map_presentation.gd,
  src/shared/map/overlay_schema.gd, src/runtime/rooms/room_bands.gd and room_plinths.gd; tested in upper_storey_town_smoke.
- (b) hand entries only: `boundaries` "none" on 1710's open sides would make a bare platform with no parapet (worse
  than the box: a drop on three sides); not recommended.
- (c) move the walk onto the wall line (half a cell south, over the side between 1611 and the wall): a hand position
  in the Grey Havens' spec, but the city wall there is the town's side pieces, not a mass a room can stand on, so it
  waits on (a).

Not built tonight: (a) is a new side kind and piece with a model look the user should see first, beyond a contained
fix; the record stays open.

## The wall top built (2026-10-15, night-walls, branch feat/wall-pieces)

The user's decision (2026-10-15): "yes, please, use meshy for generation" (option (a) with a Meshy piece).

**Decision (after a short advisory review):** a wall top's closed sides are all a parapet, not the outer side alone:
each closed side of these rooms is a drop of a storey, a side without one reads as a bare ledge (option (b)'s defect),
the words put the barricade on 1710's eastern edge, along the wall's run, and MapPresentation.outer_side() is a street
level test that every side of these rooms passes. A lower town-side version, if wanted later, is a `height` of the same
kind. The parapet is a rule, not four hand entries (it also finds the fifth, below); a hand's `side_kinds` stays the
override. It is built outside the band body (native/band_body untouched): the side stays coarse stone and RoomSides
builds a straight row of the piece instead of the room-high wall. The floor is carried down by the wall's masonry.

- The piece: assets/wallkits/low_walls/parapet-mannish.glb, a 4-unit battlement section of weathered grey ashlar (a
  breastwork 1.1 high, two merlons, crenels between and half crenels at the flat ends, so sections tile), 1.7 high and
  0.6 deep, two-sided. Meshy: picture men/walls/city-parapet (nano-banana-2, 6 credits), image-to-3D meshy-t2 (15),
  job storage/meshy/wall-city-parapet; meshy_finish.py --smooth --texture 1024, fit_box.py, bisect_mirror.py.
  Provenance: data/asset-provenance.json pack meshy-low-walls-2026-10-15. No corner piece: the rows meet square (a
  north or south row runs the whole side, a west or east row stops a wall's depth short of each corner).
- The rule, tools/found_gd/rooms/map_presentation.gd wall_top(): an open CITY room (not indoor, not walled in by a building of its
  own) whose words name the wall as whole words (WALL_TOP_WORDS: city or town wall, battlements, rampart, parapet, wall
  walk), standing over a drawn room of its frame (a storey under it, or lower in its own storey's stack:
  wall_top_under(); Wall Street 3879, with "the battlements above you" and a room stacked over it, is none).
  Not taken: Caras Galadhon's twelve wall rooms (Northern, Eastern, Western Wall, On the Wall, 22024-22027,
  22036-22039, 22522-22525), open CITY rooms over Lórien's city whose words mostly do not name the wall ("the broad
  city walls" in 22025 only): a green wall of the Galadhrim wants its own look, not the mannish battlement; question
  for the user.
  side_style() gives such a room's own closed stone sides {"kind": "parapet"} where no reading names them (the room
  across keeps its own wall on its copy). OverlaySchema.SIDE_KINDS takes "parapet" (and "low_wall", FIX.57).
- Built by src/runtime/rooms/low_wall_run.gd (LowWallRun.build(), nodes "Parapet"), called from RoomSides.build_side() for a
  closed stone side with no door, no face, not up a tree; RoomSides.walled() says such a side is not room-high.
- The floor, src/runtime/rooms/room_plinths.gd terrace_gap(): a wall top over a street (no building under it) stands on a slab
  from the floor of the room under it up to its own, in its own stone: 1710 and 1703 a storey (4.6) down to Rampart
  Road and Valinor Street, 17856 down to its tower's foot. 1750 and 3779 keep the 0.45 slab over their buildings.
- Found headless on adra.xml: five wall tops, the four of the record and Tower at the Gate (17856, Fornost: "you lean on
  the battlement"). 72 parapet sections on their closed sides (3779 east and west are its ways along the wall).
- Held by tests/upper_storey_town_smoke.gd wall_top_checks(): the wall tops are exactly these five; Rampart Road is
  none and keeps its own sides; each closed side of each is the parapet, built as Parapet pieces only, under 2 units
  high; each stands on its slab, 1710's a storey tall in its own stone. 60 checks green.

Look at (the user's eyes; nothing of this is seen yet): Atop the City Wall (1710, up from Rampart Road 1611), the
Watchtower (1703, up from Valinor Street 1642), On Top of the City Wall (1750, over the Post Office 1751), On the
Battlements (3779, Fornost's castle), Tower at the Gate (17856, Fornost). Questions for that look: does the storey-tall
slab under 1710/1703 read as the wall's mass, or should the walk move onto the wall line (option (c)); should the town
side be lower than the outer side; does the grey mannish stone sit well in the elven Grey Havens (1703, 1710, 1750), or
should those take an elven parapet; and Lórien's wall rooms (above).

## The user's answers and the elven parapet (2026-10-15, walls2, branch feat/wall-pieces-2)

- **The slab under 1710/1703** (the user: "I don't know, add a wall if in doubt"): kept as it is, the wall's mass of
  masonry a storey down to the street; the walk is not moved onto the wall line (option (c)).
- **An elven parapet for the elven towns** (the user: "Yes, use elven in both Harlond and Forlond"): one Meshy piece,
  assets/wallkits/low_walls/parapet-elven.glb, the same 4 x 1.7 x 0.6 section as the battlement of Men (a breastwork 1.1
  high of pale grey and white smooth-cut stone, a rounded coping, a carved band of flowing leaf relief, two merlons with
  curved shoulders and softly pointed tops, half crenels at the flat ends), two-sided, tileable. Meshy: picture
  elven/walls/city-parapet (nano-banana-2, text, style wall_module:elven-noldor, 6 credits), image-to-3D meshy-t2 (15),
  job storage/meshy/wall-elven-parapet; meshy_finish.py --smooth --texture 1024, fit_box.py onto [[-2,0,-0.3],[2,1.7,0.3]],
  bisect_mirror.py. Provenance: pack meshy-low-walls-2026-10-15.
- **The rule**, MapPresentation.parapet_make(): the wall top's builders by the frontage culture rule's sources -- the
  room's own readings' culture, else its place's culture (MapOverlay.place_culture()); a room with no area of its own
  takes the place its ways lead to (place_room(): the nearest room with a region). side_style() gives the parapet
  `make` "elven" there, and LowWallRun builds the piece "parapet_elven" (nodes "ParapetElven"; LowWallRun.piece_of()).
  Found: 1703 (no area; its place by its way down, Valinor Street 1642, the Grey Havens), 1710 (Rampart Road 1611)
  and 1750 (no area; 104476) are elven; 3779 (Fornost) and 17856 (no area; 116181, Fornost) keep the battlement of
  Men.
- Held by tests/upper_storey_town_smoke.gd wall_top_checks(): every parapet piece of 1703, 1710, 1750 is ParapetElven,
  none of 3779's and 17856's.
- Lórien's wall rooms: FIX.212 (the green earth wall).

Look at: 1710 (up from Rampart Road 1611), 1703 (up from Valinor Street 1642), 1750 (over the Post Office 1751): the
elven parapet; 3779 and 17856 unchanged.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1798–1812

- **FIX.71 Atop the City Wall (1710) drawn as a lone walled box on bare land, not on top of the city** (F M · U H · I M ·
  C M) *the user, screenshot 2026-10-04*: 1710 is up from Rampart Road (1611) and the coordinates say so (X 48→47,
  Z 0→1, in the Grey Havens instance), yet standing in it shows only that room, a walled square, on bare land: the
  instance's storey 1 is drawn alone, so the city under it is missing and it reads as a place of its own. The user: it
  should not be its own place. Wanted: on an upper storey that stands over the town (a wall walk, a roof, a tower top,
  an observation post), the storey below is drawn too (the town round and under it), and a wall walk is drawn as the
  top of the city wall (a walkway with a parapet; its words: a barricade with holes at the eastern edge), not a box.
  Look at MapWindow's drawn storey (map_window.gd `drawn_storey`, the frame cache) and the stacks of FIX.52. Both ways.
  **All cities** *the user, 2026-10-04: "check other rooms in the cities for the same issue"*: count headless every room
  of a town (instance or world) that stands on a storey above the town's own (wall walks, roofs, tower tops, upper
  floors of stacks) and is drawn without the town under it; list them per town and fix them the same way.
  **The town under it, done 2026-10-04 (branch fix71-upper-storey):** 123 rooms in 12 instances now draw their town under them; history in docs/history/todo-done-2026-10.md
  before (floor_storey()). Left: 39 rooms of the world (tree flets, Lórien's surroundings at z=0 over z=-1), whose
  ground floor the distant map draws under a storey over it (MapHorizon.show_ground_below()), left as they are; the
  wall walk drawn as the top of the city wall (a walkway with a parapet, not a walled box) is still open.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, walls2 (branch feat/wall-pieces-2): the elven parapet on the Grey Havens' wall tops
(1703, 1710, 1750), the slab kept by the user's answer; Lórien's wall rooms moved to FIX.212. Status
needs-verification: look at 1710, 1703 and 1750 (elven), 3779 and 17856 (of Men). No found refresh needed.

Updated: 2026-10-15 Europe/Berlin, night-walls (branch feat/wall-pieces). Built: the parapet side kind, the wall-top
rule, the masonry under the walk (section "The wall top built"). Status needs-verification: look at 1710, 1703, 1750,
3779 and 17856 in the game. No found refresh needed (side kinds and slabs are no statements the space rules read).

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens. Diagnosed, nothing changed. Next action: build option (a) (the
parapet side kind and the wall-top rule) as its own piece of work, then look at 1710, 1703, 3779 and 1750.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
