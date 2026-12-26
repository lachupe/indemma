---
id: "FIX.1753"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Black slate ceilings in 119778 119779 and 119800 draw dark slate while white/unnamed elven stone stays pale"}
topic_plan: "self"
fast_check: "test_readings_materials.py, ceilings_smoke"
deep_check: "pictures of 119779 and 119800 after bake"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "92a79ddf62ef", "verdict": "land", "check": ["ceilings_smoke"], "remaining": "Needs the bake; then lay_roof_record goes. A saved run of test_readings_materials.py.", "source": "storage/topics/bugfixing-1224b/review-independent-1753.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1753"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225i@9d3116e874"
worktree: "mume3d-bf-1753"
stage_note: "In the joint branch; with Bake maintenance for landing and bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1753", "branch": "fix/bugfixing-joint-1225i@9d3116e874", "started": "2026-12-26T04:33:06Z"}
---

# FIX.1753 — A ceiling of black slate is drawn as pale dressed stone (119778, 119779, 119800)
## Goal and scope

Request: found by the review of FIX.1702 (Bugfixing session, 2026-12-25).
Outcome: a ceiling the words call black or dark slate looks like dark slate, not like the pale stone of its people.

## Acceptance

- 119779 ("the ceiling is made of another massive sheet of black slate") and 119778 ("the large sheet of black slate") draw a dark slate ceiling.
- 119800 ("a huge piece of slate forms the ceiling") draws slate.
- Elven rooms whose words name white or no colour keep the pale dressed stone.

## Validation

test_readings_materials.py, ceilings_smoke; a picture of 119779 and 119800 after the bake.

## Decisions and evidence

No dark slate or dark stone ceiling exists: `slate` in materials.json is roof tiles, and the roof record holds one `named` layer per people, without a colour. Before FIX.1702 these rooms had white plaster.
Source: storage/topics/bugfixing-1224b/review-independent-1702.md.

## Independent review 2026-12-26 · 92a79ddf62ef · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 92a79ddf62ef
- verdict: land
- check: ceilings_smoke
- remaining: Needs the bake; then lay_roof_record goes. A saved run of test_readings_materials.py.
- source: storage/topics/bugfixing-1224b/review-independent-1753.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
