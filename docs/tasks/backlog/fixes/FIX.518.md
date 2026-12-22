---
id: "FIX.518"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.518 — Ways down into instances drawn as a cave mouth (rocks and an upright dark opening) over the stairwell
## Goal and scope

The user, 2026-11-14 ~19:45: "I see that all exits down into an instance are broken right now. All are replaced by default rocks and a
black circle standing vertically." A space entered by a way up or down stands at the stairwell of the room it is entered from as the head
of a stair or the rim of a shaft (LocalSpaceRoot.stairwell_model()). A hand's `icon` always won there, so the cave instances the map-edit
batches made today and on 11-07 ("presented as an exit down": MAPEDIT.642 Wide Cavern 117952, 379 Jagged Crevice 121446, Cellar of a
Citadel 4574, Old Pantry 13453, ...) drew PortalIcon's cave mouth -- a heap of rock with its dark opening standing upright -- over the
floor's hole. Owned path: src/runtime/world/local_space_root.gd.

## Acceptance

- Every way up or down into a space draws a stair's head or a shaft's rim (STAIRWELL_ICONS); a hand chooses between those two only; a
  model there goes by the space's `stairwell_model`. tests/stairwell_icons_smoke.gd (map tier; its rule half runs without a map).

## Validation

stairwell_icons_smoke on the shipped layers: 360 spaces entered by a way up or down; 10 drawn otherwise before (9 hand `cave`/`door`
icons on ways down, the Massive Hornet Nest's `hut` up), 0 after. Captures before/after at 117952 and 121446 in storage/downways/.

## Decisions and evidence

Not a code regression of a landing: main 594d0d6e0 and a0d8bb75d draw the rules' stairwells alike (captures 11119, 11953, 6114). The
look came from the hand layer: `icon: cave` lines for instances entered by a way down (9421482b0, map edits batch 2, 2026-11-14 05:57;
6a275b580, 2026-11-07) meeting stairwell_model()'s "a hand's choice always". The Hornet Nest (120492, up, hand `hut`) now stands as a
shaft's landing; its model, erased at a stairwell anyway, would go in `stairwell_model` if wanted.

## Handoff / resume

Updated: 2026-11-14 CET
Commit: fix/down-ways-regression
Implemented: stairwell_model() draws only STAIRWELL_ICONS; contract test.
Validation: stairwell_icons_smoke before 10 / after 0; gate below.
Next action: land (no bake needed: runtime only).
Blockers / unverified: 121446's shaft rim stands on a tall rock foot at the ridge's edge (ModelFooting), unchanged by this fix.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Wrong room captured: 379 is an open field with no way down in sight, so the stairwell vs cave-mouth look cannot be judged.

Look at: capture 121446 Jagged Crevice, 117952, 4574, 13453 down views

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/FIX.518/379-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.518/379-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.518/379-down.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.518/379-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.518/379-close.png

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 121446: the way down is a ragged black hole with black shards stuck on the edge of the ridge, between grey slab faces on a tall rock foot; from the south it still reads as a dark upright opening in rock, no stair head or shaft rim. 379 is not a room of this ticket (it is a ticket number): its pictures show an empty field with no way down. Other rooms named in the ticket not checked: 117952, 4574, 13453.

Look at: room 121446, FIX.518/121446-down.png and 121446-play-south.png

Pictures:
- <storage>/ticket-shots/1116-m1115au/FIX.518/379-play-north.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/379-play-south.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/379-down.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/379-overview.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/379-close.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/121446-play-north.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/121446-play-south.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/121446-down.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/121446-overview.png
- <storage>/ticket-shots/1116-m1115au/FIX.518/121446-close.png

## Acceptance 2026-11-17: done

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Wrong room number in ticket 121446 is the right one. Entrace works. The black square is a bit too big, but its ok

Epic: FEAT.272 (exits down and up), 2026-11-17
