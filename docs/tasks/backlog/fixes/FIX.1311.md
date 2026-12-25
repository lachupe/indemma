---
id: "FIX.1311"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "every body seen from behind shows hair or the back of the head; walk, cast and punch lab captures play facing forward"}
topic_plan: "self"
fast_check: "back-of-head render in the body check"
deep_check: "animation lab captures on the test machine"
implementers: ["Tripo player model regeneration", "bbcfe8b8-ab60-40a9-9f3a-90e70c5e5d35"]
landed: "09ce18823420 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1311 — Player bodies show a second face on the back of the head: side views went into Tripo's left and right slots swapped
## Goal and scope

Request: the user, 2026-12-20: "Alert! Models in game are double faced! There is additional face on the back of the head"; then "Rebuild all 24".
Outcome: no player body has a face on the back of its head. The 24 Tripo bodies of FEAT.661 batches 5, 10 and 11 are remade from their own pictures with the side views in the right slots, installed and checked; the cause is removed at its source (the view prompt and both body skills) and the body check renders the back of every head.
Depends on: FEAT.661.
Constraints: skills indemma-body-pictures and indemma-tripo-bodies; Mixamo rig; a bad model means a fresh model.

Fact and owner: none (assets through tools/player_bodies.py).

## Acceptance

- Every remade body seen from behind shows hair or the back of the head, never a face, and one profile per side.
- Each passes facing, the skeleton test and walk/cast/punch in the animation lab.
- The view prompt and the skills name Tripo's slot rule: left slot = the figure facing the picture's left edge.

## Validation

Back-of-head renders of every body (storage script backhead.py, now part of the body check), the FEAT.661 install checks and lab captures; quick_gate and handover_check before hand-over.

## Decisions and evidence

- Cause (2026-12-20): our side-view prompt said "the character's own left side (facing the picture's right edge)"; Tripo's left slot takes the view facing the left edge (its own front-to-views step makes them so). With the profiles in the wrong slots and symmetry=true, Tripo built a second face, in the geometry, on the back of the head. The raw Tripo models already carry it; the pictures' back views are clean.
- Test on pb08: symmetry=false hides it; the views swapped with symmetry=true removes it and gives the best head weights (32 head vertices pulled by the shoulders against 148). Fix: swap the slots, keep symmetry.
- Clean, not affected: batch 12 and pb07/pb29 (views from Tripo itself, the user's ChatGPT sheets, or a single front).
- Missed because the skeleton test rendered the face from the front and three-quarters only.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: feat/player-bodies-fix-1220 (skills; bodies to follow)
Implemented: cause found and tested; prompt and skills corrected; back-of-head render added to the body check
Validation: pb08 swap test clean
Next action: install the 24 remade bodies, check and hand over
Blockers / unverified: the 23 Tripo rebuilds running

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NEEDS-TEST fix: d621974843, 09ce188234; check: none why: assets remade and the slot rule written into the body skills; no test on main looks at it. Write: a check that renders/records the back-of-head result for every installed remade body (test_player_bodies: each body in body-plan.json has a passed back-of-head entry). Or the user's word. not checked: the back-of-head renders.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
