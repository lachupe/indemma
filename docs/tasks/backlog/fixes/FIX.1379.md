---
id: "FIX.1379"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"judgement": "The user says yes to one picture at 101448: floor and walls within about three body lengths read clearly, the backdrop stays darker"}
topic_plan: "self"
fast_check: "rule test on the light values"
deep_check: "one picture for the user"
stage: "handed-over"
branch: "fix/client-bundle-mapedits-1222@d893412e0ceddbd725e1c543cb19a6c49703aa41"
worktree: "mume3d-fixmeclient"
stage_note: "review of the merge 2026-12-22: three faults, fixed in d893412e0c; no bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-fixmeclient", "branch": "fix/client-bundle-mapedits-1222@d893412e0ceddbd725e1c543cb19a6c49703aa41", "started": "2026-12-22T09:45:57Z"}
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["lighting_smoke"], "remaining": "The user's yes to a picture at 101448", "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f"}
requests: ["MAPEDIT.1257"]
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
