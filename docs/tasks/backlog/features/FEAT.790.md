---
id: "FEAT.790"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; 4 new guide pages and webps installed"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing with guide_smoke.gd"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer (4893da4f)", "day": "2026-12-25", "sha": "42ea60fb3b", "verdict": "land", "check": ["guide_smoke"], "source": "subagent 4893da4f-055f-449b-bc99-29995365119f", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "feat/guide-pages-1-1225@42ea60fb3b"
worktree: "mume3d-guide-pages-1"
stage_note: "Ready for coordinator: reviewed PASS (42ea60fb3b), rented.sh gate --landing PASSED (5/5 Godot smokes + 29/29 Python modules)"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-pages-1", "branch": "feat/guide-pages-1-1225@42ea60fb3b", "started": "2026-12-25T19:39:26Z"}
---

# FEAT.790 — Guide new pages (Part 1): Finding your way, Fighting, Help with keys, and Reporting a problem
## Goal and scope

Request: User (2026-12-25): "Check our current wizard, proof read the facts stated. Check for missing things, for things that changes, screenshots (or rather stylized images) that need updating" and "dont ask keep working on the track".
Outcome:
- Add 4 missing pages from `<storage>/guide-update/PLAN.md` to `data/guide/pages.json` (keeping `help_the_map_grow` last):
  1. `finding_your_way` (chapter `around`): double-click travels, find a room, minimap menu, drag to pan, Reset view.
  2. `fighting` (chapter `playing`): `F1` kill / `F` flee / `Shift+F` escape / hold `Space` to escape toward a clicked minimap room, group frames, and follower orders (`Ctrl+F1`..`Ctrl+F12`).
  3. `help_with_keys` (chapter `keys_client`): hold `Alt` for key hints & timestamps, `Shift+/` for the Keymap overlay.
  4. `report_a_problem` (chapter `setup`): the flag icon on the top-right strip and `#createticket`.
- Add `tools/guide_pages_c.py` wired into `tools/guide_render.py` to render all 4 illustrations using shipped fonts, `keys.txt`, the Wandering Chronicler mascot, and current Westmarch captures (`hud-calm.png`, `bar-fight.png`).
- Commit the 4 `.webp` + `.webp.import` files and extend `tests/test_guide_keys.py`.
Depends on: FEAT.789 (merged into branch).
Constraints: ADR 0489 (Westmarch palette & shipped fonts), ADR 0556 (shipped keys). No comments in code; no absolute paths.

Fact and owner: `data/config/system/keys.txt` (`InputBindings`), `data/guide/pages.json` (`GuideBook`).

## Acceptance

- All 4 new pages exist in `data/guide/pages.json` in their planned chapters, with `help_the_map_grow` still last.
- All 4 new `.webp` and `.webp.import` files are installed in `assets/guide/` and visually verified.
- `tests/test_guide_keys.py`, `tests/guide_smoke.gd`, `ruff_check.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate feat/guide-pages-1-1225 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-25 (user): Approved 6-chapter split with missing topics added in sections II, IV, V, and VI, Wandering Chronicler mascot, and continuing the guide track without pausing.

## Handoff / resume

Updated: 2026-12-25 +01:00
Commit: feat/guide-pages-1-1225 @ 42ea60fb3b
Implemented: Added 4 missing guide pages (`finding_your_way`, `fighting`, `help_with_keys`, `report_a_problem`) to `data/guide/pages.json`, added `tools/guide_pages_c.py` wired into `tools/guide_render.py`, installed all 4 `.webp` + `.webp.import` files, and extended `tests/test_guide_keys.py`.
Validation: `rented.sh gate feat/guide-pages-1-1225 --landing --add-test=guide_smoke.gd` PASSED on `vast-9950x` (5/5 Godot smokes including `guide_smoke`, 29/29 Python modules; gate record on arch); `ruff_check` 0 findings; independent review PASS (`indemma-reviewer` 4893da4f).
Next action: coordinator lands `feat/guide-pages-1-1225` @ `42ea60fb3b`; next is the final 2 new pages (`discovery_and_offline`, `sound_and_logging_off`) + Batch C world/miniatures/instances refreshes.
Blockers / unverified: none

## Independent review 2026-12-25 · 42ea60fb3b · indemma-reviewer (4893da4f)

- reviewer: indemma-reviewer (4893da4f)
- day: 2026-12-25
- sha: 42ea60fb3b
- verdict: land
- check: guide_smoke
- source: subagent 4893da4f-055f-449b-bc99-29995365119f
- recorded_by: unregistered
