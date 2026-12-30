---
id: "FIX.2396"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-7c"
verification: {"visual": "Seen from 5944 no door stands alone in the grass by the Caravanserai"}
topic_plan: "self"
fast_check: "a smoke or Python test the fixer names"
deep_check: "picture at the camera of MAPEDIT.1611"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "mume-7c"]
stage: "in-progress"
branch: "fix/2396-loose-door-1230"
worktree: "mume3d-me-door"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "mume-7c", "machine": "archalpha", "worktree": "mume3d-me-door", "branch": "fix/2396-loose-door-1230", "started": "2026-12-30T10:31:08Z"}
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
