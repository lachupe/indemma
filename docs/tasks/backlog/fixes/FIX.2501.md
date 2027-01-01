---
id: "FIX.2501"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Weathertop reconstruction"
verification: {"scenario": "Both reciprocal stairwell faces meet, unlike a split or inconsistent pair"}
topic_plan: "self"
fast_check: "portal_read_smoke"
deep_check: "Check 4981 and 116347 using both live and baked edges"
stage: "in-progress"
branch: "mapedit/weathertop-deep-1851"
worktree: "mume3d-weathertop-deep-1851"
assignment: {"session": "01a2ce69-2e48-7ee0-9cab-971303472c6a", "name": "Weathertop reconstruction", "machine": "archalpha", "worktree": "mume3d-weathertop-deep-1851", "branch": "mapedit/weathertop-deep-1851", "started": "2027-01-01T04:23:58Z"}
implementers: ["01a2ce69-2e48-7ee0-9cab-971303472c6a", "Weathertop reconstruction", "Weathertop stairs"]
review: {"reviewer": "Stairwell independent review", "model": "Codex", "day": "2027-01-01", "sha": "b9e01569f80a", "verdict": "land", "check": ["portal_read_smoke"], "source": "storage/readings/necro-dk/stair-review.md", "topic": {}, "recorded_by": "01a2ce69-2e48-7ee0-9cab-971303472c6a"}
---

# FIX.2501 — Recognise reciprocal vertical stairwell portals in the hand placement probe
## Goal and scope

During MAPEDIT.1851 the user requested “Work on area layout, check for discrepancies, architecture.
Implement required changes, start implementing the changes”. The main placement checker rejects a valid reciprocal stair between frames. Fix the checker and fixture only. No game, map or bake edits. Preserve the edge.kind owner in bake/edges/kinds.py and the portal equality rules in tools/place_by_hand_probe.gd.

## Acceptance

- Accept 4981 down and 116347 up only with a shared vertical edge, both exits, the right passage, piece and a matching live portal.
- Keep horizontal and same-frame checks. Reject a missing, mismatched, bent or one-way link and a horizontal edge labelled vertical.

## Validation

portal_read_smoke with the 4 up and 11 down fixture and negative controls. Check the real stair from both directions in the MAPEDIT.1851 batch.

## Decisions and evidence

storage/readings/necro-dk/stair-before.log gives both failures on the existing placement. bake/edges/step.py assigns vertical passage and the shipped stairwell is vertical. The probe currently requires drawn and into-space.

## Independent review 2027-01-01 · b9e01569f80a · Stairwell independent review

- reviewer: Stairwell independent review
- model: Codex
- day: 2027-01-01
- sha: b9e01569f80a
- verdict: land
- check: portal_read_smoke
- source: storage/readings/necro-dk/stair-review.md
- recorded_by: 01a2ce69-2e48-7ee0-9cab-971303472c6a

## Independent review 2027-01-01 · b9e01569f80a · Stairwell independent review

- reviewer: Stairwell independent review
- model: Codex
- day: 2027-01-01
- sha: b9e01569f80a
- verdict: land
- check: portal_read_smoke
- source: storage/readings/necro-dk/stair-review.md
- recorded_by: 01a2ce69-2e48-7ee0-9cab-971303472c6a
