---
id: "FIX.1637"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"visual": "No grass inside hut 104736"}
topic_plan: "self"
fast_check: "a smoke of the clearing rule"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer FIX.1637", "day": "2026-12-24", "sha": "e5ec49849180", "verdict": "land", "check": ["cover_plan_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1637.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1637"]
stage: "handed-over"
branch: "fix/1637-grass-in-houses-c-1224@e5ec498491807af573d3cac28b1ef1444ea0bb40"
worktree: "mume3d-bf-1637"
stage_note: "gate passed, no bake"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1637", "branch": "fix/1637-grass-in-houses-c-1224@e5ec498491807af573d3cac28b1ef1444ea0bb40", "started": "2026-12-24T16:01:06Z"}
---

# FIX.1637 — Land grass grows through the floor of a small hut standing on the land (104736)

## Goal and scope

Seen in FIX.1622's pictures (2026-12-24): inside hut 104736, long grass stands on the wooden hut's floor. The hut is drawn small on
the land itself (scale 0.4375, world frame). By reading code, not proven: `cover_clutter.gd` `clear_of` and `cell_open` ask
`rooms_at(WORLD, cell)` with the land's cell; the hut's room is at coord (506,-77,-1), so its floor is not a cleared cell.

## Acceptance

- No land grass or land plant stands inside a roofed room drawn on the land; the grass around it stays.
- The rule holds for every such house, not for 104736 alone.

## Validation

Capture rooms: 104736

Focused check: a smoke of the clearing rule with a small house on the land.

## Decisions and evidence

Findings: `storage/topics/bugfixing-1223/b6-1622-findings.md`. Pictures: the after picture named there, 104736 east at eye height.

## Note 2026-12-24

Not the hut alone: tower 97493 is full of tall grass as well (/home/aza/mume/storage/rented/results/fix-1622-hut-black-sky-1224-1224-114359-787053/pics/tower97493-noon.png). Hut 105509 is clean.

## Independent review 2026-12-24 · e5ec49849180 · fresh reviewer FIX.1637

- reviewer: fresh reviewer FIX.1637
- day: 2026-12-24
- sha: e5ec49849180
- verdict: land
- check: cover_plan_smoke
- source: <storage>/topics/bugfixing-1223/review-1637.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
