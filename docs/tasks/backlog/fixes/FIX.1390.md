---
id: "FIX.1390"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A made-up case, two road rooms in line with one empty cell between them, has a straight road of road width", "measurement": "The count of the paths that change"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_layout_paths tests.test_way_style"
deep_check: "the rooms at 112685 on pictures after the bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
landed: "52d9e6ecb62a 2026-12-25"
landed_work: "52d9e6ecb62a"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "52d9e6ecb6", "verdict": "land", "check": ["test_layout_paths.py"], "remaining": "count of changed paths (acceptance 2) and pictures at 112685 after bake", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "52d9e6ecb62a 2026-12-25"}
stage: "live"
stage_note: "Missing to close: the rest of the work: count of changed paths (acceptance 2) and pictures at 112685 after bake; camera unclear: the text of FIX.1390 names MAPEDIT.1351; say whose request it is with task_index.py set FIX.1390 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 A made-up case, two road rooms in line with one empty cell between them, has a straight road of road width; measurement \u00b7 The count of the paths that change"
---

# FIX.1390 — A path over an empty cell between two rooms in line twists, and is a trail between two roads
## Goal and scope

Request, the user's words:

- MAPEDIT.1351, 2026-12-02, 112685 Scrub-covered Hills:
  > Fix the road 2w, it twists unexpectedly

Outcome:

A path between two road rooms in line runs straight and at road width.

Area: ways / paths. Priority: one place named, set by hand.

### Symptom

112716|north over the cell (93,-54) had offsets of -6.7 and +4.9 and a width of 1.6 between two roads.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the offsets and the width.
- Read: `crossing_offset()` in `bake/layout_py/path_rules.py` gives each end its own offset. `add_path_arm()` at `presentation.py:452` always uses the trail.

## Acceptance

- Made-up case: two road rooms in line with one empty cell between them have a straight road.
- The count of the paths that change.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
lhun1351:112685:orbit:270:0.7:60
```

## Decisions and evidence

- Map edits: MAPEDIT.1351
- None found.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-24

Branch fix/1390-twisting-path-1224 @ 6ee1b97192, pushed, not handed over, no PLEASE LAND (no gate). Cause: PathRules.record hashed an offset per crossing and GroundModel.path_rows painted free cells at trail width, also between two road rooms in line. Change: road_in_line (both ROAD terrain, every step the exit's way) gives middle offsets and the end rooms' road widths; GDScript tool twins and ground-and-ways.md updated; rule test RoadInLine added. Unrun: tests (also path_rules_smoke and the GDScript), gate, bake, pictures at 112685. Not done: count of changed paths. Unchanged: bent courses between road rooms. The verify route on this record was added at pickup by this session.

## Independent review 2026-12-25 · 52d9e6ecb6 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 52d9e6ecb6
- verdict: land
- check: test_layout_paths.py
- remaining: count of changed paths (acceptance 2) and pictures at 112685 after bake
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec
