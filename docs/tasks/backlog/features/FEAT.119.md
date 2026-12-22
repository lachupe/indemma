---
id: "FEAT.119"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/space-model"
legacy_id: "FEAT.119"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.119 — Miniatures that stand on their own cells are rooms of the world, not spaces

## Goal and scope

The user, 2026-10-26, at 103125 Dugout Room in the Brambles: "fits perfectly into the map. Why was it a miniature in the
first place?". Then: "file a task to make the 67 own-cell miniatures plain world rooms by rule (a hand can keep one as a
space), and list the 9 houses for my look." There are 16 built places, not 9; all are listed below.

**Why they are spaces now.**
- `SpaceRules` finds a place by its kind (`cave`, `house`, `enclosed`: behind a door).
- `LayoutPlacement.place()` then draws it as a miniature at scale 1, either "in place" (a delving or a place behind a door
  whose rooms fit at full size in 2x2 cells) or by the fit at scale 1.
- Its rooms then stand exactly on their own MMapper cells, full size, on one band, with nothing moved.
- It stays a space all the same: a seat (`level.land`), a footprint, the footprint's ground and discovery fog, and every
  miniature path (`realised()`, `LayoutLand.settle_on_land()`, lids and caps in `LocalSpaceRoot`). It gains nothing a
  world room cannot carry itself.
- Study: docs/tasks/archive/space-model/miniatures-2026-10-26.md, addendum 3.

**Measured** (mume3d main d71fbf5, a probe of every outdoor miniature: every member's rect equals its MMapper cell's, same
storey, no lift): 67 of 336 outdoor miniatures.
- By how they were made: 54 rule "in place", 11 rule "fit" at scale 1, 1 hand "in place", 1 hand display.
- By kind: 48 caves of one or two rooms, 2 mines or tunnels, 16 built places (below), and A Lonely Hill.

**The rule.** In `place()`, or where the display is settled: a space whose every member would stand on its own MMapper
cell at scale 1 on one band is no space. Its rooms stay rooms of the world.
- Their terrain draws them: a dug room is under the hill, a built room has its walls and roof as any built world room.
- The door they are entered by stays a door between two world rooms.
- A hand's space entry (`origin: hand`, or a hand `display`) keeps it a space. The user decides per place in map review:
  "there is no generic rule" for houses against instances (the user, 2026-10-26).
- Nothing is written to found.json by this. The rules still find the place, and the layout leaves it out.

## The 16 built places, for the user's look

Each is listed with its rule, how it was made, its way in, and its rooms with their terrain and MMapper cell.

1. `space:a-hunting-cabin`: enclosed, hut, in place, from 709 east.
   - 706 A Backyard Garden [FIELD] (42,-45)
   - 707 A Hunting Cabin [INDOORS] (42,-46)
2. `space:a-small-farmhouse`: house, fit, from 648 south.
   - 649 A Small Farmhouse (47,-52)
   - 650 A Simple Shed (46,-52)
3. `space:a-wooden-cabin`: house, hut, fit, from 2408 north.
   - 2410 A Wooden Cabin (157,-76)
   - 2411 Lessons Room (158,-76)
4. `space:an-abandoned-tavern`: enclosed, inn, in place, from 13149 north.
   - 13150 An Abandoned Tavern (331,-165)
   - 119633 A Deck [ROAD] (331,-164)
5. `space:basketmaker-s-house`: house, fit, from 104580 south.
   - 104625 Basketmaker's House (499,-89)
   - 104626 Basketmaker's Bedroom (499,-90)
6. `space:gware-s-retreat`: house, fit, from 2101 north.
   - 17531 Gware's Retreat (121,-82)
   - 17532 A Cozy Bedroom (122,-82)
   - 17533 A Horse Corral [FIELD] (121,-81)
7. `space:home-of-a-pony-breeder`: enclosed, house, in place, from 112791 east.
   - 112802 Home of a Pony Breeder (96,-68)
   - 112803 Fenced Pasture [FIELD] (97,-68)
8. `space:in-the-small-cottage`: house, hut, fit, from 12077 east.
   - 12079 In the Small Cottage (253,-162)
   - 12080 The Messy Bedroom (253,-161)
9. `space:inside-a-small-hobbit-hole`: a hand space (origin hand), so it stays a space unless the user says otherwise; from
   2263 north.
   - 2261 The Workshop (143,-88)
   - 2262 Inside a Small Hobbit Hole (144,-88)
10. `space:inside-a-small-house`: house, fit, from 18545 west.
    - 18541 A Small Barn (334,-226)
    - 18542 Inside a Small House (334,-227)
    - 18543 Kitchen (333,-227)
11. `space:left-wing-of-a-dunadan-mansion`: house, fit, from 4771 north.
    - 4765 Left Wing (233,-72)
    - 18046 Refurnished Dunadan Mansion (234,-72)
    - 18047 Right Wing (235,-72)
12. `space:old-pantry`: house, fit, from 105039 north.
    - 13463 Old Pantry (334,-183)
13. `space:roadside-alehouse`: house, inn, fit, from 157 east.
    - 778 Roadside Alehouse (50,-58)
    - 779 Kitchen (51,-58)
14. `space:the-fields-of-scary`: enclosed, keep, hand display, from 2541 south. It keeps its hand display, so it stays a
    space.
    - 2527 A Small Barn and 2531 A Toolshed [INDOORS]
    - 2528-2530, 2532, 2536-2538, the fields [FIELD] (173..178, -71..-72)
15. `space:the-huge-wooden-building`: house, fit, from 15104 south.
    - 15120 and 15121 The Huge Wooden Building (363..364,-147)
16. `space:weed-filled-courtyard`: house, fit, from 18572 east.
    - 18573 Weed-filled Courtyard (346,-247)
    - 18766 Storage Shed (346,-248)
    - 18822 Unkempt Barn (346,-246)

Rooms are INDOORS unless their terrain is given.

Also own-cell, and not caves of the `cave` rule:
- `space:bramble-tunnel` (103124 and 103125, the user's case)
- `space:a-lonely-hill` (99972, 99973)
- `space:abandoned-mine-shaft` (108349, 108350)

## Acceptance

- A census probe (as in the study, `tools/miniature_census.gd` plus the own-cell test) shows no outdoor rule-made space
  whose every member stands on its own cell at scale 1 on one band. The two hand spaces above stay.
- Captures, angled and off-screen, before and after of 103125, three of the built places and three caves.
- Each check, against those captures:
  - the room's own walls and roof or dug look;
  - its door;
  - no seat pad;
  - the body on the floor.
- `tests/miniature_census_smoke.gd` and `tests/local_spaces_smoke.gd` are updated for the smaller count. A bake follows
  (the footprints leave `laid()` and the terraces).

## Validation

A trial bake on the desktop, the map tier's space tests, `tools/quick_gate.sh` with the census and local-spaces smokes, and
the captures.

## Decisions and evidence

- The user's go, 2026-10-26.
- The user's look, 2026-10-26, places 1-7: "1 world, 2 instance, 3 world, though this hobbit houses are tricky, 4 world,
  5 instance, 6 world, thought this is also a legendhome i think, 7 world". The rule: "If we do not have to make a room a
  miniature to draw its roof, there is no reason to make it one."
  - World rooms: 1 a-hunting-cabin, 3 a-wooden-cabin, 4 an-abandoned-tavern, 6 gware-s-retreat, 7 home-of-a-pony-breeder.
  - Instances: 2 a-small-farmhouse, 5 basketmaker-s-house. Each needs a hand entry in `data/overlays/layout_hand.json`
    (display portal, evidence the user's look) so the rule does not make it a world room.
  - 8-16: world rooms by the rule, but 9 inside-a-small-hobbit-hole and 14 the-fields-of-scary, whose hand entries keep
    them spaces. The user's hobbit-house caveat applies to 9, and to 3 if its walls and roof look wrong in the captures.
  - 6: check whether Gware's Retreat is a legendhome (display `legendhome`). If it is, the user still wants it drawn as a
    world room; record how the legendhome marks it before changing the display.

## Result (2026-10-27)

The user, 2026-10-27: "Just do it"; then "If they don't fit, or its a cave in a mountain - then make it an instance", "I only
talk about the miniatures that we try to return to the actual real world right now", and, shown A Dark Cave (7266) drawn as
an open walled box once it was a world room (only a miniature draws a cave's rock and mouth), "Caves become instances".

- The rule, decided from MMapper's cells before placement, in one layout pass (MapLayout.apply_spaces(): the settle loop
  drops such a space; `MapLayout.in_world` lists them; LayoutPlacement.stands_in_world(), tried_in_world(), cave(),
  and in LayoutPlacement.place() the switch to an instance before a model's footprint is cut):
  - tried: a rules' space (`origin` rule) of rule cave, house or enclosed, in the world, with no hand display, scale or
    footprint;
  - left rooms of the world where it is no cave, no room of it has a hand's position, it is entered across a side of a world
    room into the room MMapper draws across that side, every room of it is alone on its own MMapper cell on that storey,
    its ways across sides between its rooms lead to the rooms drawn there, and the cells round its ground rooms (those
    reached from its way in across sides) hold no other room (a place behind a door at most 2 by 2 cells, as "in place");
  - a loft or a cellar reached only up or down is stacked over or under its way by the world's rules
    (RoomPositions.place_detached(), place_cellars()); the user, 2026-10-27: "Make the 25 houses with a loft or cellar world
    rooms, the loft stacked over its way as the world's cellar rule places it";
  - a tried space still drawn as a miniature at full size is an instance: `display_by` "a cave", else "not on its own cells".
  - A first try in two passes (place, then lay out again without the full-size miniatures on their own cells) was dropped:
    found.json's stored moves could not be read back in the first pass (the refresh's migration check refused it), and a
    room the world's cellar rule moved landed on another's cell.
- Hand instances for places 2 and 5 (data/overlays/layout_hand.json, display instance).
- Hand spaces are never tried (tried_in_world(): `origin` rule, no hand display): space:slopes-of-caradhras (MAPEDIT.140,
  a hand miniature that keeps 119159 out of the height solve) and space:a-steep-slope stay miniatures.
- Measured on the desktop (main 46e1d5e32, release bake d4be7f9c2):
  - 44 spaces become rooms of the world: places 1, 3, 4, 6, 7, 8, 10, 12, 13, 15, 16, A Lonely Hill, 103125's Bramble
    Tunnel and 24 of the 25 houses with a loft or cellar among them; 9 and 14 keep their hand entries; An Abandoned Mountain
    Cabin stays a space, a hand placed its rooms (its Underground Study stacked in the cabin's cell);
  - 65 become instances: 59 caves, 4 whose way in MMapper draws off the front room's side (11 Left Wing of a Dunadan Mansion
    among them), the mountain cabin, 1 whose inner ways run off its cells;
  - the census: miniatures 469 -> 359, built rooms the land stands over 68 -> 44, lifted rooms 84 -> 73, spaces off the land
    4 -> 3; tests/miniature_census_smoke.gd's ceilings lowered to those. Layout warnings: none new.
- Captures (angled, off-screen, storage/tmp/f119 on the desktop, of the two-pass try; the houses are drawn the same): the
  houses (707, 13150, 17531) and the tunnel (103125) look as before inside and from their front rooms; A Dark Cave (7266)
  is a cave mouth on the land in place of its rock knoll. Farm House (104627) and An Old Mill (11344): the ground room
  where it was, the loft lifted over or beside its way; a pit and new banks in the old bake's land by the mill, which the
  release bake redoes (unverified). Not captured: a house that became an instance.
- Trial bake of 2026-10-27 (tip 6c67fa693, `--spaces` from `found bake-input`, found.json untouched; storage/tmp/f119/trial on the desktop):
  tests/entrances_smoke.gd on the trial land: buried 0 (the shipped land: 8, a-dark-cave 99965 among them); local_spaces and
  big_places pass; miniature_census fails only on `space:mirkwood-forest -3.88` (the flagged found entry above; census 360
  miniatures, 44 covered, 73 lifted). Captures cap-trial / cap-shipped, cap2-*, cap3-*, cap4 beside it: 99965's door shows whole in
  the cave mouth (half buried on the shipped land); 14565's mouth model exists (seen with the land hidden) but the land's east bank
  covers it in the trial pictures: look there before landing.

## Handoff / resume

Updated: 2026-10-27
Branch: feat119/own-cell-rooms-2
Implemented: the rule, the two hand instances, the census ceilings
Validation: see the landing report (quick gate with the census, local-spaces, found and layout smokes)
Next action: land; found pass 1 refuses with 103 entries (98 explained by this code change, not a layer; 1 flagged: Mirkwood Forest's
patch fits at 0.667, not 1, a neighbour's room now on a cell; its migration, step-5 and step-6 checks hold): accept them (`tools/found.gd -- accept --all`, then `bake-input`), then the release bake
(the footprints of the 44 leave `laid()` and the terraces) and found pass 2; then tests/miniature_census_smoke.gd again
Bake-worker check of the trial (2026-10-27, branch tip 6c67fa693 + main d09a8b8be; no code change; scratch in storage/tmp/f119/ctl on the desktop):
- Control: main d09a8b8be's code, `found bake-input` of main's found.json, the same release recipe with `--spaces`. Its land equals the
  shipped land round 14565 (height_fine, water.bin's mask, every reach's depth: xor 0 cells); the trial differs there by -2..+2 at the
  mouth cell only. So the "natural shallow pond" of the shipped land is not in the data: the A/B that swapped the shipped `water.bin`
  into the trial put a water.bin of other reach ids beside the trial's water.json (ghost water); the real shipped, control and trial
  ponds have the same mask and depths (captures d-ship, d-ctl, d-trial, pond view). Not FEAT.119's, not the recipe's.
- 14565's bank is the cave mouth's seat, the portal code every instance cave already has: the mouth cell cut to the front room's
  floor (16.7 -> 12.2) in a bank that rises to 18.8; the model stands in the notch, whole from the front (w90, w60 views), hidden only
  from a side. The 58 caves that became instances have notches no deeper than the 42 caves that were instances before (wall
  over the mouth: median 2.7 against 3.9, largest 17.9 against 42.0). The six named (cave-5, cave-in-the-mountainside,
  dip-in-the-mountains, shallow-cave-2, strange-cave, valley-cave) and a-dark-cave show their mouths in a notch, nothing buried.
- space:mirkwood-forest: not a land fault. The trial bake took found `bake-input` of the refreshed layer (patch on 2 cells, scale
  0.667) while the test loaded the shipped found.json (stored fit [1,1,1,1], 3 cells, scale 1): the held rooms stand where the land
  was not laid for them (-3.55). The cell that went: (520, -82), room 106146 of space:a-trail-through-a-great-tree, a house that is
  now rooms of the world. Taking the found refresh (found pass 1: accept, then bake-input) makes layout and bake agree; the
  census is then to be run once more (not run here: found.json is the refresh's to write).
Blockers / unverified:
- the land under the 44 and the 65 is the old bake's until the release bake;
- a live walk into a few of the instances and the 44 world rooms, a stacked loft among them;
- caves as rooms of the world need a rock cap drawn for world rooms (RockMass, now LocalSpaceRoot.build_cap() only): a
  follow-up if the user wants them back in the world
Proposed TODO / changelog text: in the landing report
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed (TS-8 / bake gate records)
