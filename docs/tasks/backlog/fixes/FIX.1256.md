---
id: "FIX.1256"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Kit gate at 96683 north / 96979 south has walls on both sides (LONE_PIECES_MOST == 0)"}
topic_plan: "self"
fast_check: "tests/test_never_a_lone_arch.py"
deep_check: "quick_gate --landing + bake"
implementers: ["agy-ca702afd"]
landed: "4ea140c6c89f 2026-12-19"
requests: []
dropped_requests: ["FIX.1241"]
visual_proof: {"landed": "4ea140c6c89f 2026-12-19", "scope": "b938601d72a1cb6a627dcbda9af888a7abb3be0691aeca22b4ccfb91799232c5", "cameras": [], "pictures": ["<keep>/finds/after-pictures/FIX.1256/73c6bf52f2f17e134f7c63b142820977673e30b89398609a5b9aa4a5b43c3346-2026-12-24-96683-play-north.png", "<keep>/finds/after-pictures/FIX.1256/f8ff79ac942fd6f6644edfedc8fe8f9bb656db106174078b53aa57824b04f455-2026-12-24-96683-play-south.png", "<keep>/finds/after-pictures/FIX.1256/946ef61b6ac856e97cefb8d8317f3775cc36b09c06130c3b608bcbde5d7c3502-2026-12-24-96683-side-north.png", "<keep>/finds/after-pictures/FIX.1256/f2441d282c33f767bfcc6b85bfc4f372e7aa9925aa11bc5d13d1fa34baec1c4e-2026-12-24-96683-side-south.png", "<keep>/finds/after-pictures/FIX.1256/53d34bb69be66402f4adfefb09896d009cdbf6b504587c3f2e4384f715497cc3-2026-12-24-96683-overview.png", "<keep>/finds/after-pictures/FIX.1256/c7a5a2e898a184270eba62d5557992cc5a9596c3f7e4c5a308b2b4c3e4a4149a-2026-12-24-96683-close.png", "<keep>/finds/after-pictures/FIX.1256/215344ff1a26c3d8ba69ac1dc4be1abe2c5eb64ee91944645f125543126f97ab-2026-12-24-96979-play-north.png", "<keep>/finds/after-pictures/FIX.1256/2808880c1629addc9502a3e899f24ff0d49ca1f18ba333c8a58b273884995698-2026-12-24-96979-play-south.png", "<keep>/finds/after-pictures/FIX.1256/beebeca02ecffe415729d63dcedc3e4a17d3b1db778ea0b230b2844fd67c1dad-2026-12-24-96979-side-north.png", "<keep>/finds/after-pictures/FIX.1256/52d6c55ce1c4d98b2da31e221f60fc03720cdd5b5f2497ee7c0098e833418be7-2026-12-24-96979-side-south.png", "<keep>/finds/after-pictures/FIX.1256/9b864c8622f3744d8c9a114ac33b74a204be1c5728b02aa97eaedd6b56cff8e0-2026-12-24-96979-overview.png", "<keep>/finds/after-pictures/FIX.1256/b22b97bbdbed495d79e565dc566cecbc954b10df29a8bee9f4602652fe1e7dbf-2026-12-24-96979-close.png"], "condition": "Kit gate at 96683 north / 96979 south has walls on both sides (LONE_PIECES_MOST == 0)", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: no lone arch stands on the way out 96683 north / 96979 south: the narrow passage into 96979's lava strip is a plain opening between 96683's long north wall (left) and the wall corner (right), with no gate or arch piece over it (96683-close, 96683-side-north, 96683-play-north); seen from 96979 the south end of the lava strip has no arch either (96979-play-north, 96979-close, 96979-side-north)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.1256 — A kit gate on a way out with wall on one side only stands as a lone arch (96683 north / 96979 south)
## Goal and scope

Request: the FIX.1241 census over side_pieces.bin (tests/test_never_a_lone_arch.py, LONE_PIECES_MOST 1) finds one kit doorway piece with wall course on one side only: 96683:north|96979:south, a dwarven kit gate on a way out with wall posts on one side. By ADR 0427 (the user: "Never put a single archway anywhere. Never"; "thats archway with a wall, not without it") that is a lone arch.
Outcome: find why that side lays wall on one side of its gate only (the side stage's course or the gate's seat), fix it at the root for every such side, and lower LONE_PIECES_MOST to 0.
Depends on: FIX.1241.
Constraints: ADR 0427.

Fact and owner: prop.arch, the side stage's kit gate placement (`tools/facts.py who`).

## Acceptance

- The census finds no kit doorway piece with wall on one side only; LONE_PIECES_MOST is 0.
- 96683 north seen from both rooms: the gate stands in its wall.


Capture rooms: 96683, 96979

## Validation

<route with tools/task_index.py route>

## Decisions and evidence

Filed by the Stabilize session from the FIX.1241 review (<storage>/ticket-analysis-1216/review-1241.md), 2026-12-18.

## Handoff / resume

Updated: 2026-12-18 Europe
Next: a fixer, after FIX.1241's bake.

## Request link 2026-12-22

found by a census; no player reported 96683, FIX.1241 is named for the rule (requests none. dropped FIX.1241, which held camera in room 5621 at 4864:1.69:509:172.3:-4.6)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1256/73c6bf52f2f17e134f7c63b142820977673e30b89398609a5b9aa4a5b43c3346-2026-12-24-96683-play-north.png
- <keep>/finds/after-pictures/FIX.1256/f8ff79ac942fd6f6644edfedc8fe8f9bb656db106174078b53aa57824b04f455-2026-12-24-96683-play-south.png
- <keep>/finds/after-pictures/FIX.1256/946ef61b6ac856e97cefb8d8317f3775cc36b09c06130c3b608bcbde5d7c3502-2026-12-24-96683-side-north.png
- <keep>/finds/after-pictures/FIX.1256/f2441d282c33f767bfcc6b85bfc4f372e7aa9925aa11bc5d13d1fa34baec1c4e-2026-12-24-96683-side-south.png
- <keep>/finds/after-pictures/FIX.1256/53d34bb69be66402f4adfefb09896d009cdbf6b504587c3f2e4384f715497cc3-2026-12-24-96683-overview.png
- <keep>/finds/after-pictures/FIX.1256/c7a5a2e898a184270eba62d5557992cc5a9596c3f7e4c5a308b2b4c3e4a4149a-2026-12-24-96683-close.png
- <keep>/finds/after-pictures/FIX.1256/215344ff1a26c3d8ba69ac1dc4be1abe2c5eb64ee91944645f125543126f97ab-2026-12-24-96979-play-north.png
- <keep>/finds/after-pictures/FIX.1256/2808880c1629addc9502a3e899f24ff0d49ca1f18ba333c8a58b273884995698-2026-12-24-96979-play-south.png
- <keep>/finds/after-pictures/FIX.1256/beebeca02ecffe415729d63dcedc3e4a17d3b1db778ea0b230b2844fd67c1dad-2026-12-24-96979-side-north.png
- <keep>/finds/after-pictures/FIX.1256/52d6c55ce1c4d98b2da31e221f60fc03720cdd5b5f2497ee7c0098e833418be7-2026-12-24-96979-side-south.png
- <keep>/finds/after-pictures/FIX.1256/9b864c8622f3744d8c9a114ac33b74a204be1c5728b02aa97eaedd6b56cff8e0-2026-12-24-96979-overview.png
- <keep>/finds/after-pictures/FIX.1256/b22b97bbdbed495d79e565dc566cecbc954b10df29a8bee9f4602652fe1e7dbf-2026-12-24-96979-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
