# 0401 — A cave mouth with free land beyond gets a proper entrance; on flat land the small rock grows
Status: superseded by 0494
Date: 2026-12-16   Decided by: the user
Tags: caves, entrances, land   Tickets: FIX.1173, FIX.548

## Evidence
The user, 2026-12-15, on Stock Road 2972 (request f49c411ede1a272a6d98cf7705202a89): "this cave to the north needs a better
entrance. Please, fix cases where there is just ONE room, one cave, one entrace." Asked on 2026-12-16 which entrance cave mouths
on flat land should get, the user answered: "In case there is a whole room free for the cave and its entrance (I mean exit leads
into a whole room which is an instance etc), I would prefer a proper hill, mountain, cliff etc. With big or small, but proper
entrance instance. On the flatland options might be limited, then place the known icon. But possibly make it bigger, like 1.5-2
times bigger, so that it is obvious, this is the cave, this is the entrance."

## Context
Since FIX.548 (the user on 118877 E, 2026-11-17: "And its still too massive") a raising cave mouth whose land round it is flat
raises nothing: it is `unlaid` ("raised alone on flat land", bake/planes/mouth_relief.py) and the game draws the small closed
rock (CaveMouth KNOB). Only a way whose words say hillside or knoll gets a small hill on flat land (MAPEDIT.574). The 2972 north
way is such a knob: its cave, Under an Archway (2976), stands in its own frame and the world cell north of the road is free.

## Decision
- Where the cell the way leads into is free in the world (the cave's rooms stand in their own frame, an instance, so nothing of
  the world stands beyond the side), the mouth is a proper entrance set into raised land: a hill, a rock face or a cliff, big or
  small as the cell allows, with the opening in it. Flatness of the land round it does not take this away.
- Where the cell beyond is not free (another room stands there) and the land is flat, the mouth keeps the small closed rock, drawn
  1.5 to 2 times its present size so that it reads as a cave's entrance.

## Why
The user wants a cave's way in to be obvious and natural; the small rock was meant for constrained places, not for free land.

## Consequences
Refines the FIX.548 flat-land rule (bake/planes/mouth_relief.py alone_on_flat()): it now applies only where the cell beyond is
taken. Refines ADR 0043 (a cave mouth is a cliff, hill or under-rock opening): free land beyond always gets one. FIX.1173 carries
the change; the boxy mound FIX.548 removed must not return (the raise follows the land's own rules: a hill or face, not a box).

## Sources
FIX.1173, FIX.548, MAPEDIT.574, bake/planes/mouth_relief.py, bake/planes/mouth_land.py.
