---
id: "FIX.1378"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "At 1280x800 and 1920x1080 the ground takes 30 to 36 percent on opening, the window reaches lower, and a split moved by hand is kept"}
topic_plan: "self"
fast_check: "rule test on the split"
deep_check: "not needed: one HUD window"
stage: "handed-over"
branch: "fix/client-bundle-mapedits-1222@d893412e0ceddbd725e1c543cb19a6c49703aa41"
worktree: "mume3d-fixmeclient"
stage_note: "review of the merge 2026-12-22: three faults, fixed in d893412e0c; no bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-fixmeclient", "branch": "fix/client-bundle-mapedits-1222@d893412e0ceddbd725e1c543cb19a6c49703aa41", "started": "2026-12-22T09:45:51Z"}
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["inventory_layout_smoke"], "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f"}
requests: ["MAPEDIT.1425"]
---

# FIX.1378 — Inventory window: the ground list opens too small, and the window should reach lower
## Goal and scope

Request, the user's words:

- MAPEDIT.1425, 2026-12-10, 3854 By the Gate:
  > ground should have it's place - like 1/3 of the space. The window may be expanded a bit more to the lower part of the window too

Outcome:

The ground takes about a third of the split when the window opens, and the window's default height reaches further down.

Area: HUD. Priority: small; the meaning is our reading.

### Symptom

The split opens at a fixed offset of 96. The least height is 130 for carried things and 80 for the ground.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `src/runtime/hud/inventory_window.gd` (split offset and least heights).
- Inferred: that the user means the inventory window. The kept picture shows only the map.

## Acceptance

- Made-up case: at 1280 x 800 and 1920 x 1080 the ground takes 30 to 36 percent on opening. A split moved by hand is kept.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.

## Decisions and evidence

- Map edits: MAPEDIT.1425
- None found.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: inventory_layout_smoke
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f
