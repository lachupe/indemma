---
id: "FIX.2270"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; all 9 refreshed guide slides visually verified"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "landing gate with guide_smoke.gd"
review: {"reviewer": "indemma-reviewer (557ee8c1)", "day": "2026-12-29", "sha": "6a6a0ed45b62", "verdict": "land", "check": ["guide_smoke"], "source": "subagent 557ee8c1-48b2-497c-bb77-4bedcfbafa5c", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "fix/guide-refresh-1229@6a6a0ed45b62e31410054241405d524303daff45"
worktree: "mume3d-guide-refresh"
stage_note: "All guide slides re-rendered with solid Man body (no spirit ghost), world_hover.gd fixed for FEAT.797, reviewed (557ee8c1 PASS), and landing-gated"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-refresh", "branch": "fix/guide-refresh-1229@6a6a0ed45b62e31410054241405d524303daff45", "started": "2026-12-29T14:37:07Z"}
---

# FIX.2270 — Guide: refresh outdated slides, fix inverted click_on_anyone, F11/slots, fighting tooltip, and two_keyboards
## Goal and scope

Request: User (2026-12-29): "Go over the wizard again, and check for discrepancies, wrong facts, outdated images" -> "I want you to fix this, not fix ticket it".

Outcome:
- Re-render `click_on_anyone.webp` with the `FEAT.797` mouse contract (Left = examine & actions, Right = target, Double click = random label) and clarify double-click to pick up loot in both `pages.json` and `guide_render.py`.
- Update `skills_at_hand.webp` (`tools/guide_pages_b.py`) to match `F1`–`F10` and `F12` slots (`F11` reports a bug).
- Update `report_a_problem.webp` (`tools/guide_pages_c.py`) to show the `F11` keycap and current top-right strip.
- Re-render `fighting.webp` from a fresh capture so the orc hover tooltip reflects `FEAT.797`.
- Update `finding_your_way` (`pages.json` + `tools/guide_pages_c.py`) to focus on the main map (`M`) rather than double-clicking the minimap, and refresh its top-right strip capture.
- Move `two_keyboards` into `tools/guide_render.py` and re-render `two_keyboards.webp` with a current Forward+ capture (retiring the Dec 9 legacy image).
- Re-render `the_stat_corner.webp` and `sound.webp` from fresh captures showing the current vertical lower-right tools column and current top-right consent/audio strip.
- Update `prompting_keys` (`pages.json` + `prompting_keys.webp`) to mention `Tab` name completion (`FEAT.822`) and `the_built_in_client` (`pages.json`) to show `#notice $1 tells you`.

Depends on: none
Constraints: No comments in code; no absolute paths.

Fact and owner: `data/guide/pages.json`, `tools/guide_render.py`, `tools/guide_pages_b.py`, `tools/guide_pages_c.py`, `assets/guide/`.

## Acceptance

- All 9 updated `.webp` slides (`click_on_anyone`, `skills_at_hand`, `report_a_problem`, `fighting`, `finding_your_way`, `two_keyboards`, `the_stat_corner`, `sound`, `prompting_keys`) are re-rendered from fresh Forward+ captures on `origin/main` and visually inspected.
- `tests/test_guide_keys.py`, `tests/test_uid_check.py`, `tests/test_tools_conventions.py`, `ruff_check.py`, and `guide_smoke.gd` + landing gate pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `quick_gate.sh --landing --add-test=guide_smoke.gd` (or `rented.sh gate --landing --add-test=guide_smoke.gd`)

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-29 15:37 +01:00
Commit: fix/guide-refresh-1229 @ 6a6a0ed45b62e31410054241405d524303daff45
Implemented: Fixed all 10 guide discrepancies, updated `world_hover.gd:294` figure hover hint to match `FEAT.797` (`L examine · R target · 2×L label`), updated `tools/guide_capture.gd` to give the player a solid Man body (clearing `actor.marks.set_spirit(false)` so no spirit ghost appears in any slide) and `#dismiss` the examine popup after `target-card`, aligned `click_on_anyone` arrows onto Gandalf's popup and the Bree guard, and re-rendered all guide slides from fresh Dec 29 Forward+ captures.
Validation: PASS — independent review `557ee8c1` (LAND/PASS at `6a6a0ed45b`); `rented.sh gate fix/guide-refresh-1229 --landing --add-test=guide_smoke.gd` PASSED (5/5 Godot smokes incl. `guide_smoke`, 28/28 Python modules, `ruff` 0, `gdlint` 0; gate record on arch).
Next action: Coordinator lands `fix/guide-refresh-1229 @ 6a6a0ed45b62e31410054241405d524303daff45`.
Blockers / unverified: none

## Independent review 2026-12-29 · 79d48204698a · indemma-reviewer (557ee8c1)

- reviewer: indemma-reviewer (557ee8c1)
- day: 2026-12-29
- sha: 79d48204698a
- verdict: land
- check: guide_smoke
- source: subagent 557ee8c1-48b2-497c-bb77-4bedcfbafa5c
- recorded_by: unregistered

## Independent review 2026-12-29 · 6a6a0ed45b62 · indemma-reviewer (557ee8c1)

- reviewer: indemma-reviewer (557ee8c1)
- day: 2026-12-29
- sha: 6a6a0ed45b62
- verdict: land
- check: guide_smoke
- source: subagent 557ee8c1-48b2-497c-bb77-4bedcfbafa5c
- recorded_by: unregistered
