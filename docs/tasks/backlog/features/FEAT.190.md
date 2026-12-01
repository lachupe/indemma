---
id: "FEAT.190"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.190 — Mobs that trap you in the room (roots, vines) are shown and warned about when they are really there; never drawn from the map's static lines
## Goal and scope

The user, 2026-11-03, on the room-contents lines of the map ("Some thick writhing vines whip all around you", "Massive roots shift uneasily all around you", "Black roots shift uneasily ...", a growing holly bush): these are MOBS, not props, and "some mobs trap you in the room and you cannot flee, so this one is possibly really worth rendering". A creature in the map's static contents may be dead by the time the player arrives, so it is never drawn as a prop from those lines (data/items/room_objects.json drops them: FIX.349). When one is really there (Room.Chars lists it, or MUME's line shows it now) it is drawn as a figure like any mob and the room says that it holds the player (cannot flee).

The lines known to be trappers or moving plants (from the map's contents):

- A gnarly tangle of vines writhes across the ground.
- A mass of vines whips all around you.
- A tangled creeper writhes its shoots between the forest's roots upwards.
- A thick tangle of vines whip around from cracks in the earthen dome above.
- Black roots shift uneasily all around you.
- Black, thorny vines grow here, smothering the ancient trees.
- Massive roots shift uneasily all around you.
- Massive, black, oozing vines reach out from the choked canopy.
- Some black, oozing vines reach out from the choked canopy towards you.
- Some roots lie here waiting to ensnare weary travellers.
- Some thick writhing vines whip all around you (red aura).
- Some thick writhing vines whip all around you.
- Some withered twisted roots writhe towards you.

## Acceptance

- A trapper that is present is drawn as a figure (vines, roots: a model per kind from the things list) and the room card marks it ("holds you: you cannot flee").
- The map's static lines alone never draw one; they may only say in advance, on the room card before arrival, "creatures here may trap you" (a warning, not a prop), if the user wants it.
- MUME's flee refusal ("you cannot flee", wording to be read from the game or MMapper's CharRefused) marks the room's trapper as the reason.

## Validation

A rule test (a trapper line in the contents draws nothing; one in Room.Chars draws a figure); a live look in a room with roots or vines only with the user's say (it is a fight risk: never attack, flee is impossible).

## Handoff / resume

Updated: 2026-11-03 (play-test session)
Commit: none
Implemented: nothing (the lines are only kept out of the props source)
Validation: none
Next action: a worker finds which of these are in the mob database, asks the user for the models and the warning, then draws them from Room.Chars
Blockers / unverified: the exact MUME wording of the flee refusal; which models exist for vines and roots
