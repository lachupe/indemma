---
id: "FIX.1567"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "no frame land as drawn stands over a room's floor as drawn, on every frame with a land"}
topic_plan: "self"
fast_check: "instance_floors_smoke"
deep_check: "frame_land_made_up_smoke"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
landed: "b2c047bd5dfa 2026-12-24"
landed_work: "cbf62e313cba"
review: {"reviewer": "fresh indemma-reviewer subagent, wrote no code", "day": "2026-12-23", "sha": "b2c047bd5d", "verdict": "land", "check": ["instance_floors_smoke"], "source": "storage/topics/bree-finish/1223/land-over-floors-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "landed": "b2c047bd5dfa 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1567 — Instance rooms larger than one cell: the frame's land stands above the room's relief floor and cuts it in smooth curves (Bree 117669, 117090, 117663, 117660, 117077)
## Goal and scope

Request: found by FEAT.716 in Bree pictures (see "Found, 2026-12-23").
Outcome: the frame's land stays under the drawn floor of every room of an instance, whatever its size, scale or roof. World rooms and the land outside rooms do not change; the depth of the land's cut (CUT_RISE) stays FEAT.689's.
Constraints: extends the rule of FIX.504. No bake.

Fact and owner: ground.drawn_relief (src/shared/map/height/relief_height.gd)

## Acceptance

- In every frame with a land, on every storey, no point of the land as drawn stands over the floor as drawn of a room there (instance_floors_smoke).
- The land outside the rooms keeps its height, and no gap opens at a room's edge.
- The rock beside a room (SurroundField.sample()) does not change.

## Validation

- instance_floors_smoke
- frame_land_made_up_smoke
- ground_field_smoke

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found, 2026-12-23

Found by FEAT.716 in Bree pictures (storage/topics/bree-finish/1223/shots/after-forward_plus/play-117089-h13.png, play-117078-h13.png): clean curved patches of flat land lie over room floors. Cause: src/runtime/world/instance_surround.gd, the 'apart' test, hands a room's relief to FrameLand.floors_of() only when MapLayout.unit_room() holds (1x1 cell, scale 1); every other room gives its flat origin height, roofed rooms a flat socket. Measured share of floor points under the land: 117669 57 %, 117090 42 %, 117663 42 %, 117660 24 %, 117077 52 %; four 1x1 rooms 0 %. With the relief handed over for every room: 0, 7, 0, 1 and 15 %, so a smaller second cause remains. instance_floors_smoke check_land_under_floors compares flat floors only and cannot see it. Breaks the rule of FIX.504 (the land never stands over a drawn room's floor). Details: storage/topics/bree-finish/1223/ground-look.md, item 2. Same place as FEAT.689: agree with House Kit before starting.

## Note 2026-12-23

Fixed on fix/land-over-floors-1567-1223 (b2c047bd5d); 62 rooms covered before, 0 after. Not landed. Findings: storage/topics/bree-finish/1223/land-over-floors.md

## The user's decision 2026-12-23

The user, 2026-12-23 about 21:17, in the Graphics session, after the before and after pictures: "1 land"

## Independent review 2026-12-23 · b2c047bd5d · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-23
- sha: b2c047bd5d
- verdict: land
- check: instance_floors_smoke
- source: storage/topics/bree-finish/1223/land-over-floors-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
