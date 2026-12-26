---
id: "FIX.1954"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Small fixes"
verification: {"test": "tests/test_guide_keys.py and guide_smoke pass; all 3 slides use wizard mascot"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py"
deep_check: "rented.sh gate --landing"
review: {"reviewer": "indemma-reviewer (ed06b883-46cd-4b73-aff9-82e93afa3aa8)", "model": "inherit", "day": "2026-12-26", "sha": "8760c718068c", "verdict": "land", "check": ["guide_smoke"], "source": "storage/small-fixes-1225/review-guide-mascot.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "fix/guide-old-mascot-1226@8760c71806"
worktree: "mume3d-guide-mascot"
stage_note: "gate PASSED (69 s, warm_kinds_smoke + 16/16 python), guide_smoke 1/1 passed, review LAND"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-guide-mascot", "branch": "fix/guide-old-mascot-1226@8760c71806", "started": "2026-12-26T21:45:54Z"}
---

# FIX.1954 — Guide: replace old hobbit mascot on leave_it_behind, how_the_world_is_drawn, and help_the_map_grow
## Goal and scope

Request: the user, 2026-12-26 (chat): "And second thing, just noticed that some slides still feature the old mascott"
Outcome: Port the 3 remaining legacy guide slides (`leave_it_behind`, `how_the_world_is_drawn`, `help_the_map_grow`) from the old render script to `tools/guide_pages_d.py` using the wizard mascot (`guide_canvas.mascot()`), preserving exact image dimensions (`1340x692`, `1340x692`, `612x648` via `export_sheet()` reading `sheet.w`/`sheet.h`), and install refreshed `.webp` assets in `assets/guide/`.
Depends on: none (follows `FIX.1889`).
Constraints: Keep `.webp.import` files untouched, keep exact dimensions (`help_the_map_grow.webp` stays `612x648` for `guide_page_view.gd:_layout_question`), zero new comments, zero absolute paths.

Fact and owner: `data/guide/pages.json` (`GuideBook`) and `assets/guide/`.

## Acceptance

- `leave_it_behind.webp` (`1340x692`), `how_the_world_is_drawn.webp` (`1340x692`), and `help_the_map_grow.webp` (`612x648`) show the wizard mascot instead of the old hobbit mascot.
- All 3 slides render cleanly from `tools/guide_render.py` with no clipped or overlapping text/arrows.
- `tests/test_guide_keys.py`, `tests/test_file_sizes.py`, and `guide_smoke` pass.

## Validation

- Fast check: `test_guide_keys.py` and `test_file_sizes.py`.
- Deep check: `rented.sh gate --landing` including `guide_smoke`.
- Visual check: inspect all 3 rendered `.webp` files directly.

## Decisions and evidence

- Audited all 34 `.webp` files in `assets/guide/`: 31 were already rendered by `tools/guide_render.py`; only `leave_it_behind`, `how_the_world_is_drawn`, `help_the_map_grow`, and `two_keyboards` pre-dated it, and only the first 3 carried the old hobbit mascot (`two_keyboards` has no mascot).
- Source screenshots used: Dec 26 `guide_capture` run (`<storage>/rented/results/fix-guide-fighting-keymap-1226-1226-131800-1314687/`).

## Handoff / resume

Updated: 2026-12-26 CET
Commit: in progress in `mume3d-guide-mascot` (`fix/guide-old-mascot-1226`)
Implemented: porting the 3 slides in `tools/guide_canvas.py` and `tools/guide_pages_d.py`
Validation: pending render, visual inspection, review, and landing gate
Next action: render, inspect, review, gate, and hand over
Blockers / unverified: none

## Independent review 2026-12-26 · 8760c718068c · indemma-reviewer (ed06b883-46cd-4b73-aff9-82e93afa3aa8)

- reviewer: indemma-reviewer (ed06b883-46cd-4b73-aff9-82e93afa3aa8)
- model: inherit
- day: 2026-12-26
- sha: 8760c718068c
- verdict: land
- check: guide_smoke
- source: storage/small-fixes-1225/review-guide-mascot.md
- recorded_by: unregistered
