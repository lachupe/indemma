---
id: "FIX.1172"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "One frontage, five continuous floors and clear neighboring approaches", "scenario": "Walk the five rooms and return at town scale"}
topic_plan: "docs/plan/prancing-pony-art.md"
fast_check: "Compare five room rectangles and side owners with the street opening"
deep_check: "Walk in and out, check roof cutaway and a cramped miniature"
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "4a73611598d4 2026-12-16"
requests: ["58af840149f616f500ed6ef091120bc2"]
dropped_requests: ["MAPEDIT.1450"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1172 — Bree, Prancing Pony — restore five rooms at town scale and one exterior wall per edge
## Goal and scope

User request 58af840149f616f500ed6ef091120bc2, install 86c4c606, 2026-12-15, Sign of the Prancing Pony Inn 117078

> And i also just realized that the WALLS around the pony inn are the walls of the INNER ROOMS. This broke down some time ago.

The user clarified on December 15, “However the whole bree needs this look.” See ADR 0382 and MAPEDIT.1450 for the layout. First reproduce the separate miniature visibility bug in FIX.1174 while the shell still exists. Then restore the building. A town-wide kit rollout follows separately.

## Acceptance

- The square shows one outer wall with a clear entrance. No interior wall stands in front of the house, including during cutaway and return.
- All five floors meet their walls at Bree scale without a separate shell. Check the stable side previously reported in MAPEDIT.1250.
- A genuinely cramped miniature still hides its interior when closed and reveals it when entered.

## Decisions and evidence

**The user, 2026-12-16 (chat with mume-e3):** "We have a whole track to rework Bree and bree houses. Assign the ticket
to the track. You can do the first ticket though indeed - remove the model, remove the miniature, place rooms in the
actual bree. They all fit." So: no inn model as a shell, no miniature space; the five rooms are laid as ordinary Bree
town rooms in the town's own frame (the first of the two ways a worker named on 2026-12-16). The miniature check in
Acceptance moves to a genuine miniature elsewhere; FIX.1174 is no longer a step before this one. Group: Houses (Bree).

The picture confirms the second wall line. Trace its exact draw owner before changing visibility. Check the S-7 house classification in found.json, the hand layout in prancing_pony.json and the footprint in hand_20261209_place_instances.json. Removing the footprint alone leaves a room shifted away from the sign. Regenerate through the owning pipeline. Preserve side.stretch_owner in bake/side_pieces/side_stretches.py plan (ADR 0234).

## Validation

Check tests/test_side_stretches.py. Transfer the miniature-specific assertions in space_shell_smoke and body_scale_smoke to a genuine miniature and prove continuous scale at the inn. Inspect the complete routes from both sides.

Capture rooms: 117078 117079 117610 117612 117611 117080 117613 117664

## Request picture

<keep>/finds/request-pictures/FIX.1172.webp

## Request link 2026-12-22

the ticket's own request: its goal quotes it as the user request and the intake held it for this ticket. FIX.1174 fixes the fault the words describe and carries it too (requests 58af840149f616f500ed6ef091120bc2)

## Request link 2026-12-22

MAPEDIT.1450 is named for the layout only (requests 58af840149f616f500ed6ef091120bc2. dropped MAPEDIT.1450, which held camera in room 117612 at 3466.5:43.5:1219.52:3.1:50.4)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
