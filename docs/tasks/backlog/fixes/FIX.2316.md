---
id: "FIX.2316"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Woodland Shrine 21915 petals stay legible on both faces without overlapping glass."}
topic_plan: "self"
fast_check: "tests/test_lorien_shrine.py"
deep_check: "Inspect regenerated shrine pane faces at oblique angles."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
landed: "687312cbab7b 2026-12-29"
landed_work: "687312cbab7b"
review: {"reviewer": "glasscheck", "model": "Codex", "day": "2026-12-29", "sha": "687312cbab7b", "verdict": "land", "check": ["test_lorien_shrine.py"], "remaining": "Arch refreshes the stand-in hash and runs the combined gate. Motion in Godot remains unverified.", "source": "storage/topics/rv-outdoor-28/shrine-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "687312cbab7b 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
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

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
