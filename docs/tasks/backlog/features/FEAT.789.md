---
id: "FEAT.789"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; all 9 Batch B webps rendered from current Westmarch UI"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing with guide_smoke.gd"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer (aa764fe7)", "day": "2026-12-25", "sha": "c888852952", "verdict": "land", "check": ["guide_smoke"], "source": "subagent aa764fe7-e54c-42b6-a155-cc26a75da0f5", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "feat/guide-batch-b-1225@c888852952"
worktree: "mume3d-guide-batch-b"
stage_note: "Ready for coordinator: reviewed PASS (c888852952), rented.sh gate --landing PASSED (5/5 Godot smokes + 29/29 Python modules)"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-batch-b", "branch": "feat/guide-batch-b-1225@c888852952", "started": "2026-12-25T19:26:51Z"}
---

# FEAT.789 — Guide Batch B: refresh remaining 9 UI and Settings pictures
## Goal and scope

Request: User (2026-12-25): "Update the visuals too, please. Follow the idea, but propose updated visuals" and "yes, remove and go ahead, dont ask keep working on the track".
Outcome:
- Extend `tools/guide_capture.gd` to capture `settings-interface.png`, `inventory.png`, and `shop-keeper.png` in the same run.
- Extend `tools/guide_render.py` (splitting page functions into `tools/guide_pages_b.py` if needed to stay compact) to render all 9 Batch B pictures using the Wandering Chronicler mascot, shipped fonts, and current Westmarch UI captures:
  `change_it_later`, `the_built_in_client`, `where_you_are`, `the_stat_panel`, `skills_at_hand`, `what_you_carry`, `keepers_and_teachers`, `panels_and_the_map`, `actions_make_buttons`.
- Update `skills_at_hand` text in `data/guide/pages.json` and `tests/test_guide_keys.py` to reflect the newly landed `F1`–`F12` default slot bindings (`1183cc70db`).
Depends on: FEAT.783 (landed on main).
Constraints: ADR 0489 (Westmarch palette & shipped fonts), ADR 0556 (shipped keys). No comments in code; no absolute paths.

Fact and owner: `data/config/system/keys.txt` (`InputBindings`), `data/guide/pages.json` (`GuideBook`).

## Acceptance

- All 9 Batch B `.webp`s are regenerated from fresh Westmarch UI captures and the Wandering Chronicler mascot via `tools/guide_render.py`.
- `skills_at_hand` in `data/guide/pages.json` and `skills_at_hand.webp` reflect `F1`–`F12` pressing slots 1–12.
- `tests/test_guide_keys.py`, `tests/guide_smoke.gd`, `ruff_check.py`, `gdlint_check.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate feat/guide-batch-b-1225 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-25 (user): Approved proceeding straight into Batch B ("yes, remove and go ahead, dont ask keep working on the track") and Wandering Chronicler mascot ("Go for 1").

## Handoff / resume

Updated: 2026-12-25 +01:00
Commit: feat/guide-batch-b-1225 @ c888852952
Implemented: `tools/guide_pages_b.py` + `tools/guide_render.py`, extended `tools/guide_capture.gd` (with `Protocol.MMAPPER_*` constants), updated `skills_at_hand` in `data/guide/pages.json` and `tests/test_guide_keys.py` for `F1`–`F12`, and installed all 9 refreshed Batch B `.webp`s (`change_it_later`, `the_built_in_client`, `where_you_are`, `the_stat_panel`, `skills_at_hand`, `what_you_carry`, `keepers_and_teachers`, `panels_and_the_map`, `actions_make_buttons`).
Validation: `rented.sh gate feat/guide-batch-b-1225 --landing --add-test=guide_smoke.gd` PASSED on `vast-9950x` in 141 s (5/5 Godot smokes including `guide_smoke` and `architecture_smoke`, 29/29 Python modules; gate record on arch); `ruff_check` and `gdlint_check` 0 findings; independent review PASS (`indemma-reviewer` aa764fe7).
Next action: coordinator lands `feat/guide-batch-b-1225` @ `c888852952`; continue guide track with Batch C (world/camera/miniatures/instances + new pages).
Blockers / unverified: none

## Independent review 2026-12-25 · 2ada2ee9b2 · indemma-reviewer (aa764fe7)

- reviewer: indemma-reviewer (aa764fe7)
- day: 2026-12-25
- sha: 2ada2ee9b2
- verdict: land
- check: guide_smoke
- source: subagent aa764fe7-e54c-42b6-a155-cc26a75da0f5
- recorded_by: unregistered

## Independent review 2026-12-25 · c888852952 · indemma-reviewer (aa764fe7)

- reviewer: indemma-reviewer (aa764fe7)
- day: 2026-12-25
- sha: c888852952
- verdict: land
- check: guide_smoke
- source: subagent aa764fe7-e54c-42b6-a155-cc26a75da0f5
- recorded_by: unregistered
