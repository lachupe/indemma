---
id: "FIX.2405"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
landed: "9a70735520aa 2026-12-30"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["stair_vault_smoke"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "9a70735520aa 2026-12-30", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
requests: []
dropped_requests: ["MAPEDIT.1626"]
implementers: ["Bugfixing"]
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2405 — Dum Khazdul 51: the vault is not drawn, the mine carts of 52 above hang in the air
## Goal and scope

Request: found by High Worker on 2026-12-30 while checking the pictures of the Dum Khazdul ramp (MAPEDIT.1626); no user report.
Outcome: room 51 (mume:5794796, south of the ramp 97313, a stair up to 52) draws its own vault, so that one no longer looks through it into 52, whose mine carts and crates seem to hang in the air. From 97313 the same hole shows as black over the wall of 51.

## Acceptance

- From 51, looking up in any direction, its vault is closed, except for an opening over the stair to 52 if the stair needs one.
- From 97313, looking through the way to 51, no black shows over 51's south wall.

## Validation

Pictures `51:eyes:180:0.35` and `97313:eyes:165:0.12`. A test that fails while the vault is missing.

## Decisions and evidence

- The fault is on main bfe3f8e1bf too, so the ramp's branch did not bring it: `storage/rented/results/main-1230-115537-1348570/pics/room-51-south.png`. The same view on the ramp's branch: `storage/rented/results/fix-dum-khazdul-ramp-client-1230-1230-115537-1348571/pics/room-51-south.png`.
- In both pictures the skirts, piers and corbels of 51 are drawn; its vault and ribs are not.
- Not reproduced headless: a MapWindow at 97313 with ceilings on builds 51's ceiling whole (`plan["hole"]` empty, rays from the floor meet the vault at 4.9 m everywhere). So look at what differs in the running game: the hole taken from the stair's anchor (`RoomCeiling.plan_for`, `opening_for`) or something that hides or cuts the vault later. Cause unknown.

## Handoff / resume

Updated: 2026-12-30
Next action: build the room as the running game does (enter 51) and print the hole of its ceiling plan.

## Independent review 2026-12-30 · 9a70735520aa · Opus reviewer aa1a9a6f6b5e1e003 (independent, read only)

- reviewer: Opus reviewer aa1a9a6f6b5e1e003 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 9a70735520aa
- verdict: land
- check: stair_vault_smoke, ceiling_halls_smoke
- source: storage/topics/bugfixing-1230/review-308.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · f7606b7a04e1 · bugfixing-review-311

- reviewer: bugfixing-review-311
- model: opus
- day: 2026-12-30
- sha: f7606b7a04e1
- verdict: land
- check: stair_vault_smoke
- source: storage/topics/bugfixing-1230/review-311.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: stair_vault_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Request link 2026-12-31

only the picture check in which the fault was seen, no request (requests none. dropped MAPEDIT.1626, which held camera in room 97313 at -60:-4.58:142:206:-7.3)

## Note 2026-12-31

Built by a worker of the Bugfixing session; the ramp ticket was only the picture check in which the fault was seen.

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
