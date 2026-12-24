# 0135 — A settlement's own side on the open land is a row of houses, its words' course, or open; never a kit wall
Status: accepted
Date: 2026-11-25   Decided by: the user (the rule), Fable (the order of the look), through the coordinator
Tags: walls, sides, houses, cities   Tickets: FEAT.271 (step 1b), FIX.530

## The user's words
> In the outside world, I'd like not to use kit walls. For the houses we should use some models and proper socketing.

## Context
FIX.530 closed a town's side with no way out with a room-high town wall, "its houses' backs": KitFace.of() gave it cause `building`, and the bake
laid room-high kit modules there (Witfurrows 2744/2746, Tookbank 2339, Frogmorton 1918/1919, Ancient Settlement 13453, Harlond East Gate 1122).
Fable chose option (c) for FEAT.271 step 1b on 2026-11-25; the user unparked it for open-world settlements only.

## Decision
On the world's land (a room drawn at its cell's full size, no frame), a side KitFace marks `town` (a town's own side, no roofed room at it) is
decided by the bake, in this order (bake/side_houses.py):
1. a sentence of either room about this side names a wall: the town wall's own modules (the ring's stone module) on the side line;
2. the side's own words name its course (a fence, a hedge): that course;
3. the town room's words name ruins: the ruin course;
4. the town room's words name houses or a village: a row of installed house models of its people (the area first: hobbit houses only in the
   Shire, [0126](archive/0126-hobbit-looks-need-the-shire.md); then the words; a dwarven place takes the Mannish stand-in, an elven place none, so its
   side stays open until an elven house exists), backs on the side line, fronts to the room, on the room's floor;
5. else nothing (Fable E1), held by the bake.
No kit module is laid on such a side (tests/test_side_houses.py `Contract`). Open places keep FIX.530's low parapet. The town's ring
([0127](archive/0127-every-building-walled-every-town-ringed.md)) stands as before, beyond the side line, behind a row's backs.

## Why
The villages' words say houses ("formed by little houses of hobbits"); a low field wall would fence a village off its own road; keeping the kit
wall keeps a drawer the user decided to delete (Fable, 2026-11-25).

## Consequences
Refines FIX.530's mechanism (its intent stays: no street side stands empty without a reason) and [0086](archive/0086-shire-houses-follow-shire-culture.md)
(open-world buildings get models, not kit walls). Not now (the user): rooms of instances and miniatures (Tharbad, Bree, Lorien), rooms drawn
smaller than their cell (Cobblestone Street 110560), and Hobbiton (space:north-farthing-lane), which keep what they have.

## Sources
FEAT.271 "Plan 2026-11-25" step 1b; bake/side_houses.py; tools/found_gd/edges/kit_face.gd.

## Amendment 2026-12-24 (FIX.534 item 1): two named elven archways
> They should be elven. Send to house kit anyways. He is reworking the city.

The user said it of the archway of Crab Lane north to the Back Yard (1685 north, 1686 south, Grey Havens) and of the Stairway north to the
Graceful Archway (8050 north, 105212 south, Rivendell). These two ways, and only these, are laid as a whole elven kit wall across the side with
the elven gate doorway (`wallkits/elven/gate-open`) in place of a client arch in a course of `town_wall` pieces. They are named in
`tools/place_by_hand/house_exceptions.json` under `kit_ways` (edge key, the room's words, the user's words); `side_kits.named_ways()` reads the
table and `side_kits.decide()` returns "lay" for a named way that has its doorway, in the open world as elsewhere. No room id stands in code.
The rule above stands for every other side; the ratchet in tests/test_open_world_kits.py stays at 0 and exempts these two keys by name.
Not done here: the black plank wall of 105212 (FIX.1672), carvings and climbing plants (no such elven wall part exists), a low small arch for
the Havens lane (the elven kit has only the 3.6 m gate-open).
