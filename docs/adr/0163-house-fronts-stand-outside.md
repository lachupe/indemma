# 0163 — A house stands outside its doorway; inside its room only against the wall, clear of the core
Status: accepted
Date: 2026-11-28   Decided by: the user (via the coordinator)
Tags: houses, placement   Tickets: FEAT.271

## The user's words
Five answers of 2026-11-28, on the house pads of package s1128g:
> Outside, may overlap neighbour

> One house, both doors

> Same rule as the rest

(of the hand-placed fronts that stood inside their rooms: they follow the rule; the hand `inside` option goes)

> Full size, level to 1855

(Green Street, front 1855 S: room 1856's north door leads into the same house, and 1856's floor lies 0.8 under 1855's)

> Inside, against the wall

(the 14 houses with no free spot outside: the land drops beyond the fill limit, water, the neighbour's walk at the line, a cave mouth)

## Context
The laptop's verdict on the 12 house pads of s1128g: 4 passed, every one a front stood beyond its room's side line; 6 had the house
reaching into the room the player stands in and 2 drew no house at all, every one a front stood inside its room (9944 W: the camera inside
a shed wall). The detector bake/house_faults.py counts these at the land stage and the release verify: `core` (a model box over its front
room's walkable core), `no_model`, `double` (a second drawer of one house). A dry run of the land stage on the s1128g world gave core 40,
double 2, no_model 2 under the old rule.

## Decision
bake/building_fronts.py lay() and lay_all():
- A house (any building front: tower, house, hut, chapel, gate) stands outside its doorway, its front on the side line. Its model box may
  lie on the next room's edge strip (between that room's side line and its walkable core), never on another room's core or walk, on water,
  a cave mouth's land or another's door.
- Where the doorway's spot is taken it slides along the side, nearest spot first, its door staying on the doorway's side line.
- The fronts of one building stand one model, at its main way first; the other rows say `with` and the game stands nothing there.
- When one house has doors from two rooms whose floors differ by no more than the bake's walkable step (bake.json heights `step_max`,
  grid.STEP_MAX, 2.4 units; building_fronts.STEP_MOST), the house is drawn at full size at the front room's doorway and the land under it
  is levelled to the front room's floor, over the other door's threshold too; that door takes the step (the row's `steps`), and the
  release's door check (doors.faults()) allows exactly that step. Further apart, the other door's threshold is held as before.
- Only where no spot outside holds anywhere along the side, the bake's last resort stands the house inside its front room along that
  wall (`inside`, its back 0.25 or a fine point more short of the line), shrunk so its box never reaches the room's walkable core (the
  detector's core). Where not even a house of the stage's LEAST depth (4 units) fits between the wall and the core, no model stands and
  the row says why (`no_ground`, reported by the verify's `house_no_model`).
- No hand stands a front inside: a hand line's `inside` is refused by the bake (hand_of()), SpaceEntries.hand_front() no longer gives
  it, and tools/house_waves.py proposes no inside seat.
- The verify's `house_core` and `house_double` fail on any; `house_no_model` is a warn line naming its fronts.

## Why
A house inside the room it is entered from stood where the player stands (s1128g's laptop verdict). Not otherwise recorded.

## Consequences
- The old inside seat (a third of the room, the room's middle kept clear, FIX.539 and FIX.665's squeeze-in) is gone; the only inside
  placement is the automatic last resort above. The game's inside-front drawing (BuildingFront.placed_of(), RoomExits.inside_fronts())
  stays: the last resort uses it.
- Dry run on the s1128g world: core 40 -> 0, double 2 -> 0, no_model 2 -> 2 (7816 E: a cliff rises in the room's own east strip;
  972 W: its core 1 unit from the side, water beyond). Held pads: 10969 N unchanged, 21270 W at its full hand size, 1855 S full size at
  the doorway, levelled to 1855, 1856 N stepping 0.77.
- Refines 0062, 0085 and 0146 (where the socket stands) and agrees with 0158 (an icon between two rooms keeps out of their middles).

## Sources
FEAT.271 "Decisions and evidence"; bake/building_fronts.py, bake/house_faults.py, bake/doors.py faults(); data/count_bands.json;
the dry tools in storage/house-pads-0162 (README.txt).
