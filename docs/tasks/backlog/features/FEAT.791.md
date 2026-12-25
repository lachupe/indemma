---
id: "FEAT.791"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; 3 new guide pages and webps installed"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing with guide_smoke.gd"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer (bc43f34d)", "day": "2026-12-25", "sha": "9c4036eb10", "verdict": "land", "check": ["guide_smoke"], "source": "subagent bc43f34d-dee9-4ee8-9d79-2d901ef27041", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "feat/guide-pages-2-1225@9c4036eb10"
worktree: "mume3d-guide-pages-2"
stage_note: "Ready for coordinator: reviewed PASS (9c4036eb10), rented.sh gate --landing PASSED (4/4 Godot smokes + 23/23 Python modules)"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-pages-2", "branch": "feat/guide-pages-2-1225@9c4036eb10", "started": "2026-12-25T19:45:35Z"}
---

# FEAT.791 — Guide new pages (Part 2): Logging off, Discovery and offline play, and Sound
## Goal and scope

Request: User (2026-12-25): "Check our current wizard, proof read the facts stated. Check for missing things, for things that changes, screenshots (or rather stylized images) that need updating" and "dont ask keep working on the track".
Outcome:
- Add the final 3 missing topic pages from `<storage>/guide-update/PLAN.md` to `data/guide/pages.json` (keeping `help_the_map_grow` last):
  1. `logging_off` (chapter `playing`): renting at an innkeeper to keep gear vs `quit` (drops gear) and link-death.
  2. `discovery_and_offline` (chapter `setup`): Discovery mode (`Settings › Gameplay & Discovery`) and Offline play (offline characters, gear menu › `World` time/weather/snow controls).
  3. `sound` (chapter `setup`): top-right sound strip, `Settings › Sound & Alerts`, and player sound overrides (`user://sounds`).
- Add renderers for `logging_off`, `discovery_and_offline`, and `sound` in `tools/guide_pages_c.py`, render and install their `.webp` + `.webp.import` files.
Depends on: FEAT.790 (merged into branch).
Constraints: ADR 0489 (Westmarch palette & shipped fonts). No comments in code; no absolute paths.

Fact and owner: `data/guide/pages.json` (`GuideBook`).

## Acceptance

- All 3 new pages exist in `data/guide/pages.json` in their planned chapters (`playing` and `setup`), with `help_the_map_grow` still last.
- All 3 `.webp` and `.webp.import` files are installed in `assets/guide/` and visually verified.
- `tests/test_guide_keys.py`, `tests/test_uid_check.py`, `tests/guide_smoke.gd`, `ruff_check.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate feat/guide-pages-2-1225 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-25 (user): Approved 6-chapter split with missing topics in sections IV and VI, Wandering Chronicler mascot, and continuing the guide track without pausing.

## Handoff / resume

Updated: 2026-12-25 +01:00
Commit: feat/guide-pages-2-1225 @ 9c4036eb10
Implemented: Added final 3 missing guide pages (`logging_off` in `playing`, `discovery_and_offline` and `sound` in `setup`, keeping `help_the_map_grow` last), added their renderers to `tools/guide_pages_c.py`, and installed their `.webp` + `.webp.import` files.
Validation: `rented.sh gate feat/guide-pages-2-1225 --landing --add-test=guide_smoke.gd` PASSED on `vast-9950x` in 97 s (4/4 Godot smokes including `guide_smoke`, 23/23 Python modules; gate record on arch); `ruff_check` 0 findings; independent review PASS (`indemma-reviewer` bc43f34d).
Next action: coordinator lands `feat/guide-pages-2-1225` @ `9c4036eb10`; remaining optional track item is Batch C world/miniatures/instances picture refreshes + walking the whole guide in-game with the user.
Blockers / unverified: none

## Independent review 2026-12-25 · 9c4036eb10 · indemma-reviewer (bc43f34d)

- reviewer: indemma-reviewer (bc43f34d)
- day: 2026-12-25
- sha: 9c4036eb10
- verdict: land
- check: guide_smoke
- source: subagent bc43f34d-dee9-4ee8-9d79-2d901ef27041
- recorded_by: unregistered
