---
id: "FIX.1379"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "The user says yes to one picture at 101448: floor and walls within about three body lengths read clearly, the backdrop stays darker"}
topic_plan: "self"
fast_check: "rule test on the light values"
deep_check: "one picture for the user"
requests: ["MAPEDIT.1257"]
landed: "00fee9da0fae 2026-12-22"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Mapedits", "Tickets Verification", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "verify-reviewer-1224", "model": "sonnet", "day": "2026-12-24", "sha": "b252bf33cf02", "verdict": "land", "check": ["lighting_smoke"], "remaining": "the user's yes on one picture at 101448", "source": "<storage>/verify-queue/review-green-1224.md", "landed": "00fee9da0fae 2026-12-22", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1379 — The light the player carries is too weak under rock
## Goal and scope

Request, the user's words:

- MAPEDIT.1257, 2026-11-28, 101448 A Domed Chamber:
  > i guess the light of the lantern should be stronger, lighter
- MAPEDIT.1257, 2026-12-01, at 101448:
  > Same

Outcome:

Show the user the proposed 1.1 and a pool of about three body lengths, then set what they pick.

Area: light. Priority: asked twice.

### Symptom

The values are those from before the request.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `src/runtime/render/cave_light.gd` has LANTERN 0.6 and LANTERN_FALLOFF 0.55. Its comment says the tuning waits for one look with the user.

## Acceptance

- Made-up case: in a dark test cave the floor three body lengths away is lighter than today, and the backdrop is not.
- At 101448 the floor and walls within about three body lengths read clearly, the backdrop stays darker than the rock, and the user says yes to one picture.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
lantern:101448:orbit:0:0.7:18
```

## Decisions and evidence

- Map edits: MAPEDIT.1257
- FIX.796 (closed with this part open), FEAT.610, FEAT.117.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: lighting_smoke
- remaining: The user's yes to a picture at 101448
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Verification 2026-12-22: failed

The landing efd2add3708f names it in a `Fixes:` trailer, but its rooms (101448) printed the same before and after the package (tools/room_changes.py show FIX.1379): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The 'Verification 2026-12-22: failed' above is void. It came only from an unchanged room print, and the landing efd2add3708f baked nothing, so no room could change (FIX.1571). It also removed the stored review; the same review of 2026-12-22 is recorded again below, unchanged.

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: lighting_smoke
- remaining: The user's yes to a picture at 101448
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md; restored 2026-12-23, wiped by the void print check (FIX.1571)
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Answer 2026-12-24

Shown room 101448 on that day's main (<storage>/verify-queue/plan-1224/FIX.1379/101448-player.png) with "A (recommended): not good enough yet, so send it back to be made brighter and reach further. B: it is good enough, close the ticket.", the user answered: "a". Cause (read, with the light formula): fa170ac50a made the falloff steeper (0.55 to 0.66) and its "half at three body lengths" left out the slant from the lantern 2 units up; the floor there got 17% of the floor under the figure. Change: fix/1379-lantern-1224 @ b252bf33cf02: LANTERN 1.1 to 1.8; falloff 0.66 to 0.31, from LANTERN_POOL_SHARE = 0.25. Unrun: every Godot test (lighting_smoke edited), gate, review, the picture. Not landed. Next: gate, independent review, land, then a new picture of 101448 for the user.

## Independent review 2026-12-24 · b252bf33cf02 · verify-reviewer-1224

- reviewer: verify-reviewer-1224
- model: sonnet
- day: 2026-12-24
- sha: b252bf33cf02
- verdict: land
- check: lighting_smoke
- remaining: the user's yes on one picture at 101448
- source: <storage>/verify-queue/review-green-1224.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
