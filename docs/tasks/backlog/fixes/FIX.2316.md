---
id: "FIX.2316"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"scenario": "Woodland Shrine 21915 petals stay legible on both faces without overlapping glass."}
topic_plan: "self"
fast_check: "tests/test_lorien_shrine.py"
deep_check: "Inspect regenerated shrine pane faces at oblique angles."
review: {"reviewer": "glasscheck", "model": "Codex", "day": "2026-12-29", "sha": "687312cbab7b", "verdict": "land", "check": ["test_lorien_shrine.py"], "remaining": "Arch refreshes the stand-in hash and runs the combined gate. Motion in Godot remains unverified.", "source": "storage/topics/rv-outdoor-28/shrine-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
stage: "handed-over"
branch: "fix/lorien-panes-29"
worktree: "mume3d-lorien-panes-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-lorien-panes-29", "branch": "fix/lorien-panes-29", "started": "2026-12-29T12:48:58Z"}
---

# FIX.2316 — Separate the Woodland Shrine stained glass petals from the pane in Lórien
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers fix the remaining issues, including the shrine in Lorien. And show me the Rivendell walk once the bake lands.”

## Acceptance

- The petals in Lórien's Woodland Shrine 21915 cover the glass once without flicker.
- Preserve the stained colours, lead and two-sided view.

## Validation

Run tests/test_lorien_shrine.py. View the regenerated glass obliquely from both sides.

## Decisions and evidence

See storage/topics/rv-outdoor-28/elven-review.md and the room description. Keep the existing map and exits.

## Independent review 2026-12-29 · 687312cbab7b · glasscheck

- reviewer: glasscheck
- model: Codex
- day: 2026-12-29
- sha: 687312cbab7b
- verdict: land
- check: test_lorien_shrine.py
- remaining: Arch refreshes the stand-in hash and runs the combined gate. Motion in Godot remains unverified.
- source: storage/topics/rv-outdoor-28/shrine-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
