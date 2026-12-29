---
id: "FEAT.892"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit Rivendell"
verification: {"visual": "Extend the valley leaf, star and lancet motifs to columns while preserving the original kit dimensions, entrances, wall fit, cutaways and performance."}
topic_plan: "self"
fast_check: "tests.test_rivendell_parts"
deep_check: "Inspect both approaches after bake"
review: {"reviewer": "stonefirst and stonehigh", "model": "Codex", "day": "2026-12-29", "sha": "c8e0764eb1db", "verdict": "land", "check": ["test_rivendell_parts.py"], "remaining": "Look for daylight through the joints and repeated shaft relief.", "source": "storage/topics/rv-outdoor-28/stonehigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "feat/rv-stone-29"
worktree: "mume3d-rv-stone-29"
stage_note: "For Arch House Kit combined 1229a gate. c8e0764eb1dbd8aceae854f90c05935019dc86f1. 18 parts tests and two pillar joint checks passed, 16 textures verified. Merged into Arch 1229a. Miniature requires roof refresh. Look for daylight through the joints and repeated shaft relief."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stone-29", "branch": "feat/rv-stone-29", "started": "2026-12-29T09:39:10Z"}
---

# FEAT.892 — Give Rivendell columns distinct Elven relief and variation
## Goal and scope

House kit user 29 December 2026. “Great, keep going. What about the walls, columns and arches? Can we give them the same level of elven detail and variation? Show me the walk once the bake lands.”

Extend the valley leaf, star and lancet motifs to columns while preserving the original kit dimensions, entrances, wall fit, cutaways and performance.

## Acceptance

- Extend the valley leaf, star and lancet motifs to columns while preserving the original kit dimensions, entrances, wall fit, cutaways and performance.

## Validation

Capture rooms: 8036, 8037, 8050, 101335, 101336
Check tests.test_rivendell_parts and the walk after bake.

## Independent review 2026-12-29 · c8e0764eb1db · stonefirst and stonehigh

- reviewer: stonefirst and stonehigh
- model: Codex
- day: 2026-12-29
- sha: c8e0764eb1db
- verdict: land
- check: test_rivendell_parts.py
- remaining: Look for daylight through the joints and repeated shaft relief.
- source: storage/topics/rv-outdoor-28/stonehigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
