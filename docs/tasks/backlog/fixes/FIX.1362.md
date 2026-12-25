---
id: "FIX.1362"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "9581 north shows no diamond outline; 117078 shows a trade sign on a bracket or a board; symbols read at play distance"}
topic_plan: "self"
fast_check: "rule test: warning and trade sign on installed models"
deep_check: "landing gate and pictures"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "00fee9da0fae 2026-12-22"
landed_work: "d893412e0ced"
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["sign_kit_smoke", "prop_prefabs_smoke"], "remaining": "Pictures of 9581 and 117078; whether the symbols read at play distance", "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f", "landed": "00fee9da0fae 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1362 — Every sign in the game is a modern diamond board: use the installed medieval sign models
## Goal and scope

Request, the user's words:

- MAPEDIT.1130, 2026-11-20, 9581 Grazed Field:
  > we had a ticket and started working on the actual midieval signs and billboards and posts. We shall not use this modern rounded or squarish signs
- MAPEDIT.1130, 2026-12-01, at 9581:
  > All, absolutely all signs in the whole game use the modern turned square symbol. No sign of the midieval signs.

Outcome:

Warnings stand on a medieval board or post, and trade signs hang on the installed bracket or board. The symbols must still read.

Area: signs. Priority: the user asked twice; it is the same everywhere.

### Symptom

9581 north stands a no-riding warning. `ks2_sign_board_wall` and `ks2_sign_hanging_bracket` are installed, and no rule, bake file or game file names them.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `src/runtime/bodies/sign_kit.gd:282` `warning_sign()` builds each warning from `diamond_outline()` (line 259). `trade_sign()` (line 503) builds shop signs from code.

## Acceptance

- Made-up case: a warning and a trade sign are each built on an installed sign model.
- 9581 north shows no diamond outline. 117078 shows a trade sign on a bracket or a board.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture rooms: 9581, 117078

Capture lines:

```
grazed-field-sign:9581:orbit:0:0.5:15
trade-sign:117078:orbit:0:0.5:15
```

## Decisions and evidence

- Map edits: MAPEDIT.1130
- FEAT.11 and FIX.797 are done; neither changed the look.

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
- check: sign_kit_smoke, prop_prefabs_smoke
- remaining: Pictures of 9581 and 117078; whether the symbols read at play distance
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
