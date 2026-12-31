---
id: "FIX.2436"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["513cf17fa4141b9c23927a655da790b3"]
verification: {"scenario": "From 8206 the small camp is open and reads as a camp"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
landed: "f7e769d42c0d 2026-12-31"
landed_work: "b5a4bc435ed5"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ea87550717", "verdict": "land", "check": ["miniature_outside_smoke"], "source": "<storage>/topics/bugfixing-1230/review-337.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "f7e769d42c0d 2026-12-31"}
visual_proof: {"landed": "f7e769d42c0d 2026-12-31", "scope": "e9086530ff85346c22c3513dc852b7795b5c2c88905e590a9c94c5552bcc2b0d", "cameras": ["8206|6736:127.21:275:166.2:-8.1"], "pictures": ["<keep>/finds/after-pictures/FIX.2436/846c62e7cfc2f8535ef50a02e8b2eea6163e5680c428b24100403ea358e928c9-2026-12-31-own-camera.png", "<keep>/finds/after-pictures/FIX.2436/d66eddc7f2920fbbfc565f6bc4a951ac4c59f0f2b2e3a776cc016cf763b04faa-2026-12-31-t2436-near.png", "<keep>/finds/after-pictures/FIX.2436/7a755fcddeaf613a8f7b8d0c8f770ce6292ec5c19a719b42a6b0f7a017a1e4aa-2026-12-31-t2436-near-high.png"], "condition": null, "head": "cf91cbf3ad17567dfcf8eee134f8f8fe5f6df548", "reason": "yes: FIX.2436/own-camera.png, the big dark block is gone from the player's view, a low stone-walled hut under a plank lean-to roof stands there; FIX.2436/t2436-near.png and t2436-near-high.png show its front open, with floor and fire ring"}
closed: "2026-12-31"
---

# FIX.2436 — Misty Mountains: the small camp by the Source of the River is a solid block covered in dark rock
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> the camp is somehow full solid, covered in something

Room 8206 (Trail through the Mountains), request 513cf17fa4141b9c23927a655da790b3, picture `<keep>/finds/request-pictures/513cf17fa4141b9c23927a655da790b3.webp`, camera `{"fov_degrees": 72, "heading_degrees": 166.2, "looking_down_degrees": -8.1, "position": [6736, 127.21, 275]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- Seen from 8206 and 8211 the camp reads as a camp: open, with nothing solid filling or covering it.
- If the cause is a rule (a roof, a rock cover or a lid put on an open camp), it is cured for every camp.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture, first person from 8206 looking south-south-east, shows a large closed block with sloped sides of dark rock, a pale rim and a black flat top, where the camp should be.
- The camp meant is probably room 8236: 8211 (south of 8206) says "to the east you spy a small camp", and its exit east goes to 8236. To be confirmed from the camera in the request.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · ea87550717 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ea87550717
- verdict: land
- check: miniature_outside_smoke
- source: <storage>/topics/bugfixing-1230/review-337.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.2436/846c62e7cfc2f8535ef50a02e8b2eea6163e5680c428b24100403ea358e928c9-2026-12-31-own-camera.png
- <keep>/finds/after-pictures/FIX.2436/d66eddc7f2920fbbfc565f6bc4a951ac4c59f0f2b2e3a776cc016cf763b04faa-2026-12-31-t2436-near.png
- <keep>/finds/after-pictures/FIX.2436/7a755fcddeaf613a8f7b8d0c8f770ce6292ec5c19a719b42a6b0f7a017a1e4aa-2026-12-31-t2436-near-high.png
