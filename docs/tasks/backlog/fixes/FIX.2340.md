---
id: "FIX.2340"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "Keep the column rule for stacked flights. Verify a lateral landing by matching the top tread to the deck edge and return opening, rejecting gaps, backwards runs and sideways drift."}
topic_plan: "self"
fast_check: "tests/test_way_columns.py"
deep_check: "Check both northern bridge ends with the bake way verifier"
review: {"reviewer": "landingreview", "model": "Codex", "day": "2026-12-29", "sha": "0de83982fa5e", "verdict": "land", "check": ["test_way_columns.py"], "source": "storage/topics/rv-outdoor-28/landing-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-stair-landing-29"
worktree: "mume3d-rv-stair-landing-29"
stage_note: "Stair rim check independently reviewed at 0de83982fa. Both pairs replayed and deliberate misalignments rejected. Sent to Arch for combined gate."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stair-landing-29", "branch": "fix/rv-stair-landing-29", "started": "2026-12-29T16:02:16Z"}
---

# FIX.2340 — Check the actual edge landing of a stair up to a raised deck
## Goal and scope

House kit user 29 December 2026. “Keep an eye on the gate, fix any failures and show me the Rivendell walk once the bake lands. Especially the northern bridge and stairs.”
hk-sides-trial11. In the approved layout the western stair centre lies outside the deck. The flight ends at its edge. The upper return marker sits inside the opening.

## Acceptance

- Keep the column rule for stacked flights. Verify a lateral landing by matching the top tread to the deck edge and return opening, rejecting gaps, backwards runs and sideways drift.

## Validation

Replay both pairs with the staged rectangles. No geometry change.

## Independent review 2026-12-29 · 0de83982fa5e · landingreview

- reviewer: landingreview
- model: Codex
- day: 2026-12-29
- sha: 0de83982fa5e
- verdict: land
- check: test_way_columns.py
- source: storage/topics/rv-outdoor-28/landing-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
