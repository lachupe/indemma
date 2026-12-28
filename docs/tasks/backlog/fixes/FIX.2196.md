---
id: "FIX.2196"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "8036 eyes 90 pitch 0.11 clear 12.5 shows supported gallery, carved stone, readable shaded arch and finished stair with open access. Verify 8058 footing outside."}
topic_plan: "self"
fast_check: "geometry and material checks"
deep_check: "matched views after bake"
review: {"reviewer": "entry_review and entry_fresh", "model": "Codex", "day": "2026-12-28", "sha": "032d87e020ea", "verdict": "land", "check": ["lighting_smoke"], "remaining": "Verify matched post-bake view and check supports on descent.", "source": "storage/topics/rivendell-final-1228/entry-review.md and entry-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "fix/rv-light-28"
worktree: "mume3d-rv-light-28"
stage_note: "Both stair galleries, carved stone, daylight. All 7 Godot checks passed. Preview in storage/topics/rivendell-final-1228/entry-x. Repeat entry.views after new package."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-light-28", "branch": "fix/rv-light-28", "started": "2026-12-28T17:11:42Z"}
---

# FIX.2196 — Rivendell entrance gallery ceiling, carved stone, stair and shadow under the observatory
## Goal and scope

User on Dec 28, “Keep going, please. Have the workers improve the ceiling, the stairs and the stonework around the arch. It is still very dark under there. Show me the same view after the next bake.

Also is the dome sort of flying without the basement?”

Follow ADR 0548 and building.storey_slot. Preserve painted entry, access, walk surfaces and cutaway.

## Acceptance

- Give the gallery a finished underside and a pale carved stone edge. Keep open stair holes.
- Make the stair side and painted arch legible under the gallery without changing world exposure or time.
- Check whether the glass dome has support and explain the view from below.
- Compare 8036 east at pitch 0.11 in clear weather at 12.5 after the next bake.

## Validation

Test the geometry and light rules, then inspect the same approach and the observatory externally.

## Decisions and evidence

Previous camera in storage/topics/rivendell-final-1228/paint.views on the test machine.

## Handoff / resume

House kit Rivendell, following integration/rv-stairs-1228.

## Independent review 2026-12-28 · 032d87e020ea · entry_review and entry_fresh

- reviewer: entry_review and entry_fresh
- model: Codex
- day: 2026-12-28
- sha: 032d87e020ea
- verdict: land
- check: lighting_smoke
- remaining: Verify matched post-bake view and check supports on descent.
- source: storage/topics/rivendell-final-1228/entry-review.md and entry-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
