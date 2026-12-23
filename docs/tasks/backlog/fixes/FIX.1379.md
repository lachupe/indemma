---
id: "FIX.1379"
kind: "fix"
status: "needs-verification"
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
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["lighting_smoke"], "remaining": "The user's yes to a picture at 101448", "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md; restored 2026-12-23, wiped by the void print check (FIX.1571)", "landed": "00fee9da0fae 2026-12-22", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96"}
stage: "shots"
stage_note: "Missing to close: the rest of the work: The user's yes to a picture at 101448; the picture check (the request stores a camera)"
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
