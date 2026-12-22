---
id: "MAPEDIT.106"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.106"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.106 — Bear Den 119627 an instance, its way in a small cave opening in the Redhorn Pass's north face (15158)

## Request

Request: the user, 2026-10-25 (through the coordinator), verbatim: "119627 - make it an instance".
Rooms / stable keys: 119627 Bear Den (mume:367357; MMapper 368,-150; CAVERN, DARK; one way, south to 15158); 15158 The
Redhorn Pass (mume:656654; 368,-151; MOUNTAINS; north 119627, south 119610, east 15161).
Words: 15158 "here to the north and south rough grey faces of rock enclose you. In the northern face, a small opening to
perhaps a cave can be seen."; 119627 "The little opening to the south allows only a slight draft of the cold mountain air
into the cozy cave."
Expected result: 119627 off the outdoor grid in an instance of its own; 15158's north way a Portal, a small cave opening set
into the rock face on 15158's north side (MAPEDIT.90 round 3's inset mouth: an opening recessed into the wall, no full cave
model in front, the cave hidden in the terrain behind); the cell at 368,-150 back to the mountain's rock.

## Edit and acceptance

Batch / shared handoff: branch mapedit/bear-den-instance (from origin/main 6bc91345b).
Edit / owned layer entries: tools/place_by_hand/mapedit106_bear_den.json -> data/overlays/layout_hand.json
space:bear-den-redhorn (new hand space): rooms [119627], display instance, icon and kind cave, front "15158 north", its
Portal's footprint stated inside 15158 against its north side (0.44 across at (368, -150.72)), so the fit placer does not
stand the mouth on the freed cell (as round 1 of MAPEDIT.90 stood the Bear's Cave on 8988's). Evidence with the user's
words, tag mapedit106-bear-den.
The cell 368,-150: no room holds it once the space is taken (place_by_hand check: 119627 in space:bear-den-redhorn, the
portal "footprint_by hand"); the land there is the bake's, so the mountain's rock over it comes with the next bake (found
refresh, then the land), and with it the rock face behind the mouth.
The inset: ModelFooting.inset() sets the mouth into the face only where the land behind it rises as a wall
(wall_foot()). On the shipped land (headless tools/entrance_seating.gd) the mouth is not inset yet: behind it lies the
den's old flat floor. After the bake the mountain stands there; check it then (captures).
Undo: drop space:bear-den-redhorn from layout_hand.json (its evidence ends with the tag) and delete the spec.
Dependencies / unresolved choices: the next trial bake (the freed cell's rock and the face the inset reads).

## Result and handoff

Status then: applied on the branch, needs the bake and the user's look.
Validation: place_by_hand check (the room in its space, the portal by hand; the two "do not meet" lines are the
instance's way across frames, as for every instance); quick gate (see the branch's report).
Captures: off screen, waiting for the machine (the trial bake held it): 15158 looking north, inside the den.
Found refresh: needed after landing (hand layer changed).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
