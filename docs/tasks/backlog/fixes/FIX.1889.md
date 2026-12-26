---
id: "FIX.1889"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; fighting focuses on core combat and help_with_keys is removed"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing with guide_smoke.gd"
track: "UX & UI track"
implementers: ["92f36bc5", "Guide update"]
stage: "in-progress"
branch: "fix/guide-fighting-keymap-1226"
worktree: "mume3d-guide-polish"
stage_note: "Refocus fighting slide on core combat and remove help_with_keys"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-polish", "branch": "fix/guide-fighting-keymap-1226", "started": "2026-12-26T11:26:01Z"}
---

# FIX.1889 — Guide: focus fighting slide on core combat and remove help_with_keys slide
## Goal and scope

Request: User (2026-12-26) after seeing the new slides in-game: "Why focus on followers and ctrl+F buttons?" and "Also, do not focus on keymap and holding Alt".
Outcome:
- Rewrite `fighting` in `data/guide/pages.json` and redraw `assets/guide/fighting.webp` (`tools/guide_pages_c.py`) so both footer and picture focus on core combat (`F1` kill, `F` flee, `Shift+F` escape, hold `Space` + click minimap to escape that way, `Z` peeks at exits) without `Ctrl+F1..F12` follower orders.
- Remove the dedicated `help_with_keys` page from `data/guide/pages.json`, `tools/guide_pages_c.py`, and delete `assets/guide/help_with_keys.webp` (+ `.webp.import`).
- Update `tests/test_guide_keys.py` accordingly.
Depends on: FEAT.790 (landed on main).
Constraints: No comments in code; no absolute paths.

Fact and owner: `data/guide/pages.json` (`GuideBook`).

## Acceptance

- `fighting` headline, footer, body, and `fighting.webp` focus on core combat without `Ctrl+F1..F12` follower orders.
- `help_with_keys` is removed from `pages.json`, `tools/guide_pages_c.py`, and `assets/guide/`.
- `tests/test_guide_keys.py`, `tests/test_uid_check.py`, `ruff_check.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate fix/guide-fighting-keymap-1226 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-26 (user): Do not focus on followers / `Ctrl+F` buttons on `fighting`, and do not focus on keymap and holding `Alt`.

## Handoff / resume

Updated: 2026-12-26 +01:00
Commit: fix/guide-fighting-keymap-1226 (in progress)
Implemented: pending render, review, and gate.
Validation: pending.
Next action: re-render `fighting.webp`, verify visually, review, gate via `rented.sh`, and hand over.
Blockers / unverified: none
