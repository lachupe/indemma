---
id: "FEAT.792"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; all 9 Batch C webps refreshed from current world captures"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing with guide_smoke.gd"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer (38636fda)", "day": "2026-12-25", "sha": "cdf983f586", "verdict": "land", "check": ["guide_smoke"], "source": "subagent 38636fda-3474-402c-8f82-552fba20bbc5", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "feat/guide-batch-c-1225@cdf983f586"
worktree: "mume3d-guide-batch-c"
stage_note: "Ready for coordinator: reviewed PASS (cdf983f586), rented.sh gate --landing PASSED (5/5 Godot smokes + 22/22 Python modules)"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-batch-c", "branch": "feat/guide-batch-c-1225@cdf983f586", "started": "2026-12-25T22:45:35Z"}
---

# FEAT.792 — Guide Batch C: refresh world, camera, miniatures, and instances pictures
## Goal and scope

Request: User (2026-12-25): "Update the visuals too, please. Follow the idea, but propose updated visuals" and "remove the worktrees and continue".
Outcome:
- Extend `tools/guide_capture.gd` to capture current Forward+ world, camera-view, weather/time, instance, and non-Hobbiton miniature views in one run (`world-high`, `world-third`, `world-first`, `world-night`, `world-rain`, `inst-outside`, `mini-outside`, `mini-inside`).
- Add `tools/guide_pages_d.py` wired into `tools/guide_render.py` to refresh all 9 remaining Batch C pictures using the Wandering Chronicler mascot, shipped fonts, `keys.txt`, and fresh Forward+ world captures:
  `miniatures`, `instances`, `this_is_indemma`, `what_it_gives`, `a_new_way_to_see`, `land_light_weather`, `three_ways_to_see`, `walking`, `walking_from_above`.
- Replace rejected Hobbiton in `miniatures.webp` with Wooden Barn (outside + inside window cutaway), and drop the hollow-trunk doodle from `instances.webp` (ADR 0440: hollow trunks are miniatures).
Depends on: FEAT.791 (landed on main).
Constraints: ADR 0440 (hollow trunk is a miniature), ADR 0489 (shipped fonts & Westmarch palette), ADR 0498 (no seasons except snow), ADR 0502 (Hobbiton rejected as miniature example). No comments in code; no absolute paths.

Fact and owner: `data/config/system/keys.txt` (`InputBindings`), `data/guide/pages.json` (`GuideBook`).

## Acceptance

- All 9 Batch C `.webp`s are regenerated from fresh Forward+ world captures via `tools/guide_render.py` + `tools/guide_pages_d.py`.
- `miniatures.webp` no longer shows Hobbiton; `instances.webp` no longer draws a hollow trunk.
- `tests/test_guide_keys.py`, `tests/guide_smoke.gd`, `ruff_check.py`, `gdlint_check.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate feat/guide-batch-c-1225 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-25 (user): Approved continuing straight into Batch C ("remove the worktrees and continue").

## Handoff / resume

Updated: 2026-12-25 +01:00
Commit: feat/guide-batch-c-1225 @ cdf983f586
Implemented: Extended `tools/guide_capture.gd` (`--set=all|ui|world`, overworld third-person `117097`, indoor first-person `117488`, `close_all()` after `capture_ui()`), added `tools/guide_pages_d.py` wired into `tools/guide_render.py`, and installed all 9 refreshed Batch C `.webp`s (`this_is_indemma`, `what_it_gives`, `a_new_way_to_see`, `instances` without hollow trunk, `miniatures` with Wooden Barn instead of Hobbiton, `land_light_weather` with indoor first-person, `three_ways_to_see`, `walking`, `walking_from_above`).
Validation: `rented.sh gate feat/guide-batch-c-1225 --landing --add-test=guide_smoke.gd` PASSED on `vast-9950x` in 146 s (5/5 Godot smokes including `guide_smoke` and `architecture_smoke`, 22/22 Python modules; gate record on arch); `ruff_check` and `gdlint_check` 0 findings; independent review PASS (`indemma-reviewer` 38636fda).
Next action: coordinator lands `feat/guide-batch-c-1225` @ `cdf983f586`; all guide update work in `<storage>/guide-update/PLAN.md` is complete and ready for the user's in-game walk-through.
Blockers / unverified: none

## Independent review 2026-12-25 · cdf983f586 · indemma-reviewer (38636fda)

- reviewer: indemma-reviewer (38636fda)
- day: 2026-12-25
- sha: cdf983f586
- verdict: land
- check: guide_smoke
- source: subagent 38636fda-3474-402c-8f82-552fba20bbc5
- recorded_by: unregistered
