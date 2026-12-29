---
id: "FIX.2266"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Correct NB10 old drawer and wall findings using actual roof ownership and open platform geometry. Keep both ratchets strict."}
topic_plan: "self"
fast_check: "tests.test_house_drawers_ratchet"
deep_check: "Inspect both approaches after bake"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "in-progress"
branch: "fix/hk-drawers-29"
worktree: "mume3d-hk-drawers-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-hk-drawers-29", "branch": "fix/hk-drawers-29", "started": "2026-12-29T08:36:50Z"}
---

# FIX.2266 — Keep fitted roofs and open watch platforms off the legacy wall path
## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Correct NB10 old drawer and wall findings using actual roof ownership and open platform geometry. Keep both ratchets strict.

## Acceptance

- Correct NB10 old drawer and wall findings using actual roof ownership and open platform geometry. Keep both ratchets strict.

## Validation

Capture rooms: 18766, 18809, 18818, 18822, 101436, 101438, 98356
Run tests.test_house_drawers_ratchet. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.


## Handoff / resume

Initial implementation on fix/hk-drawers-29.
