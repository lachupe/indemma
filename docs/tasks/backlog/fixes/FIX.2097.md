---
id: "FIX.2097"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UX toolbox"
verification: {"scenario": "No button stands after the own hit-point bar; the wimpy line still drags and the key still works"}
topic_plan: "self"
fast_check: "unit_frame_smoke"
deep_check: "landing gate"
implementers: ["01a2b849-5b39-7700-85b4-8a0a16b65ae4", "01a2b84a-c9a0-7783-93b5-f394b0197c22", "Side buttons", "Toolbox", "UX toolbox", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "feat/side-buttons-1227b"
worktree: "mume3d-side-buttons"
stage_note: "Take over and finish. Uses revised joint history at a9914bfecd. Show the toolbox before landing."
assignment: {"session": "01a2b849-5b39-7700-85b4-8a0a16b65ae4", "name": "UX toolbox", "machine": "archalpha", "worktree": "mume3d-side-buttons", "branch": "feat/side-buttons-1227b", "started": "2026-12-27T16:20:55Z"}
---

# FIX.2097 — Remove the wimpy 999 heart button beside the own hit-point bar
## Goal and scope

Request (the user, 2026-12-27): "Remove the max hp button next to avatar btw."
Outcome: the gold heart after the own hit-point bar (`change wimpy 999`, flee at the first blow) is gone.

## Acceptance

- No button stands after the own hit-point bar.
- A click or drag on the bar still sets the wimpy; `#change wimpy 999` and a key bound to it still work.

## Validation

wimpy_bar_smoke, unit_frame_smoke.

## Decisions and evidence

- It is the only button beside the bar (request picture `2b5651b9ca065a59b5e5ede1add715b7`). It takes back the button part of FEAT.512 (the user, 2026-12-03: "there also needs to be a button and bind to set wimpy to 999"); the bind stays.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: own commit on feat/side-buttons-1227
Blockers / unverified: none
