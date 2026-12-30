---
id: "FIX.2396"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Seen from 5944 no door stands alone in the grass by the Caravanserai"}
topic_plan: "self"
fast_check: "a smoke or Python test the fixer names"
deep_check: "picture at the camera of MAPEDIT.1611"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "mume-7c"]
landed: "6213cbfe962c 2026-12-30"
landed_work: "a637e7c5743d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "951605691fa0", "verdict": "land", "check": ["model_leaf_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-188.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "6213cbfe962c 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2396 — A plank door stands alone in the grass by the Caravanserai, no wall around it (seen from 5944)
## Goal and scope

Request: found while judging the pictures of MAPEDIT.1611 on 2026-12-30 (main 595e56391a). The user's picture for that ticket shows the same door; the words there were about the ground and the house.
Outcome: no door leaf of the Caravanserai house stands without a wall when the house is seen from the road. The house itself (now on 6164) keeps its place.
Depends on: nothing. MAPEDIT.1611 moved the house to 6164 and passed its picture check.
Constraints: candidates by the map's exits, not proven: `pinedoor` between 6161 and 6165, `sturdydoor` between 6164 and 6167. Find the door's writer before changing anything.

## Acceptance

- Seen from 5944 at the camera of MAPEDIT.1611, no door stands alone in the grass north of the Caravanserai house.
- Inside the house every door still stands in its wall (6161, 6164, 6165, 6167).

Capture rooms: 5944 6164 6165

## Evidence

- <storage>/topics/mapfix-1230/shots/MAPEDIT.1611/5944-player.png (door left of the house)
- <storage>/topics/mapfix-1230/shots/MAPEDIT.1611/5944-overview.png

## Note 2026-12-30

Cause and scope: storage/topics/mapfix-1230/2396.md (one door on the map, 6161|6165; no bake). Fixed by Bugfixing in c55a819819 with tests/model_leaf_smoke.gd on fix/2389-found-doors-1230; released to that session. For the picture: 5944, pose 5130.47,20.91,705.54, heading 203.9, down 25.5.

## Independent review 2026-12-30 · 969faab22fce · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 969faab22fce
- verdict: land
- check: model_leaf_smoke
- source: storage/topics/bugfixing-1224b/review-independent-186.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-30 · 951605691fa0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 951605691fa0
- verdict: land
- check: model_leaf_smoke
- source: storage/topics/bugfixing-1224b/review-independent-188.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
