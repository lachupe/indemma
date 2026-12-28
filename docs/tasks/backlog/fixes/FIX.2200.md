---
id: "FIX.2200"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
verification: {"scenario": "Show connected bearing from the Observatory through arched supports from the valley. Keep both stair openings, the painted entrance plaque and routes clear."}
topic_plan: "self"
fast_check: "Check springing, headroom and stairs"
deep_check: "7995 and 8036 matching camera captures"
review: {"reviewer": "boughreview and boughfresh", "model": "Codex", "day": "2026-12-28", "sha": "a16d33e19be9", "verdict": "land", "check": ["elven_lids_map_smoke"], "remaining": "Inspect the baked descent, bridge, gallery plaque and rim on the combined map.", "source": "storage/topics/rivendell-final-1228/bough-review.md and bough-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "integration/rv-groves-28"
worktree: "mume3d-rv-groves-28"
stage_note: "Both reviewed. Gate 7/7 and 43 Python modules passed. Inspect post-bake forest and supports via storage/topics/rivendell-final-1228/arcade.views. Arch-only preview available in arcade-preview."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-groves-28", "branch": "integration/rv-groves-28", "started": "2026-12-28T18:24:32Z"}
---

# FIX.2200 — Give Rivendell Observatory visible arched supports from the valley
## Goal and scope

User, 28 December 2026, “Yes, please. Have the workers improve the supports under the dome. May be some arches between the columns? It still looks like it is flying from the valley.”

Follow ADR 0548 and ADR 0171. Preserve room layout and walking routes.

## Acceptance

- Show connected bearing from the Observatory through arched supports from the valley. Keep both stair openings, the painted entrance plaque and routes clear.
- Inspect the entrance from the descent at 7995 in clear daylight.

## Validation

Check springing, headroom and stairs. Check against storage/topics/rivendell-final-1228/entry-x on Arch.

## Decisions and evidence

The previous preview showed a thinly supported upper room and extensive bare hillside from the descent.

## Handoff / resume

House kit Rivendell. Based on fix/rv-light-28.

## Independent review 2026-12-28 · a16d33e19be9 · boughreview and boughfresh

- reviewer: boughreview and boughfresh
- model: Codex
- day: 2026-12-28
- sha: a16d33e19be9
- verdict: land
- check: elven_lids_map_smoke
- remaining: Inspect the baked descent, bridge, gallery plaque and rim on the combined map.
- source: storage/topics/rivendell-final-1228/bough-review.md and bough-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
