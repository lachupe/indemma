---
id: "FEAT.860"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"scenario": "Room-specific elven architecture follows the readings without changing movement or exposing hidden rooms"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare kit assignments against room texts and audit coverage"
deep_check: "Inspect generated exteriors and interiors on the next baked world"
review: {"reviewer": "elvenfresh", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "273aa8e3b6dc", "verdict": "land", "check": ["test_edhil_ruins.py", "test_side_kits.py"], "remaining": "Visual verification on the next baked world remains pending.", "source": "Independent final comparison by elvenfresh, 25 fields across 16 rooms. Retry cleared at 273aa8e3b6, import order and Bake merges. See storage/topics/elven-1228/review2.md and review1.md.", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit"]
stage: "handed-over"
branch: "integration/elven-places-1228"
worktree: "mume3d-elven-places-1228"
stage_note: "Both reviews passed, 16 guarded edits, waiting on next package bake and visual checks. Scope and findings storage/topics/elven-1228."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-elven-places-1228", "branch": "integration/elven-places-1228", "started": "2026-12-28T11:31:22Z"}
---

# FEAT.860 — Ost-in-Edhil surface ruins and surviving elven kit details
## Goal and scope

The user on 28 December 2026 wrote “Yes, please. Have workers go through all the remaining elven places and adapt them to the new kit. Give Amanrandil a proper marble temple of his own.

And also start a very important worker on ost-in-edhil. At first just may be update the elven kit, and may be fix the low hanging fruits - most obvious issues”

Ost-in-Edhil, first surface pass. Keep the underground workshop ticket separate.

## Acceptance

- Surviving elven buildings show appropriate kit details and obvious material errors are corrected. Ruined openings stay open.
- Preserve exits, room connectivity, hidden places and authored materials. Check each change against room evidence.

## Validation

Compare room assignments and kit plans, then inspect representative rooms in the next baked world.

## Note 2026-12-28

First surface pass in storage/topics/elven-1228/edhil.md, 128 rooms surveyed. 7 rooms and 24 wall sides changed, keeping interior walls blind and breaches open. Exact half-height masonry over the dismantled shop needs separate work. Workshop interiors remain FIX.1509. Inspect from 13326 west, 13312 east, 13324 inside, 13325 west after baking.

## Independent review 2026-12-28 · 00fa4749e601 · elvenfresh

- reviewer: elvenfresh
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 00fa4749e601
- verdict: land
- check: test_edhil_ruins.py, test_side_kits.py
- remaining: Visual verification on the next baked world remains pending.
- source: Independent final comparison by elvenfresh at 00fa4749e6, 25 fields across 16 rooms. See storage/topics/elven-1228/review2.md and review1.md.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-28 · 273aa8e3b6dc · elvenfresh

- reviewer: elvenfresh
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 273aa8e3b6dc
- verdict: land
- check: test_edhil_ruins.py, test_side_kits.py
- remaining: Visual verification on the next baked world remains pending.
- source: Independent final comparison by elvenfresh, 25 fields across 16 rooms. Retry cleared at 273aa8e3b6, import order and Bake merges. See storage/topics/elven-1228/review2.md and review1.md.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
