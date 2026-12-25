---
id: "FIX.1360"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Standing in 707 and inside it, the house round the player keeps its walls and floor when it fades"}
topic_plan: "self"
fast_check: "house roof smoke"
deep_check: "picture of 707 after landing"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1360 — A house drawn round the player fades out whole, so its inside looks like an open floor
## Goal and scope

Request, the user's words:

The ticket holds no words of the user, only its title, written by FIX.1203. The user's picture of 2026-12-16 shows an open floor with a ghost of the cabin.

Outcome:

Fade only the parts between the camera and the player.

Area: house kit / view. Priority: inferred to hit every house model drawn round its room.
On the House kit list of 2026-12-21.

### Symptom

707 holds Small_Cabin.glb with `house_inside: true` in the census and in the bake, so the data is right. In the game the whole cabin fades.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: with `keeps_inside`, `front_blocks()` at `src/runtime/rooms/map_roof.gd:1246` answers whether the model covers the player. `src/runtime/world/window_roofs.gd:341` and `local_space_root.gd` (about line 1217) then fade the whole model. A model round the player covers them from every side. This applies while see-through walls are on.

## Acceptance

- Made-up case: with the player inside a house model, the far walls stay solid from four camera angles.
- Inside 707 the far walls are solid. From 706 the cabin stands whole.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
lhun1459:707:orbit:0:0.6:26
```

## Decisions and evidence

- Map edits: MAPEDIT.1459
- FIX.1203 (stray windows only). FIX.1327 (a house's own door missing from inside).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-21

707 is one of 55 rooms whose `look` names a model while the standing model in `rooms.json.gz` is empty (FIX.1396). Check first whether the cabin is a model or a kit house in the bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
