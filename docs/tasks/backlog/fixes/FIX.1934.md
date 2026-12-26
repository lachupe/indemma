---
id: "FIX.1934"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/guide_smoke.gd verifies palette setting row below stays in sync with PaletteCard previews"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/guide_smoke.gd and tests/test_guide_keys.py"
deep_check: "rented.sh gate --landing --add-test=guide_smoke.gd"
review: {"reviewer": "indemma-reviewer (be45c172)", "day": "2026-12-26", "sha": "a7db695e6294", "verdict": "land", "check": ["guide_smoke"], "source": "subagent be45c172-d4e4-479a-89be-6dd2ab140ab9", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "fix/guide-palette-selector-1226@a7db695e62948af9705f51cdef9759f5311c763f"
worktree: "mume3d-guide-palette"
stage_note: "Guide palette selector clarity fix reviewed (be45c172 PASS) and landing-gated"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-palette", "branch": "fix/guide-palette-selector-1226@a7db695e62948af9705f51cdef9759f5311c763f", "started": "2026-12-26T16:59:21Z"}
---

# FIX.1934 — Guide: make palette selector choice obvious with prompt text and selected option row below
## Goal and scope

Request: User (2026-12-26) on the `choose_your_look` palette selector page in the guide:
> "The palette selector - does it work? is it clear that selection is desired?"
> "it should just be more obvious, as text and selected option below etc"

Outcome:
- Stop skipping `preview_setting` in `GuidePageView._fill_setting()` so the `Palette` label and toggle buttons appear in the bottom setting row during walk/menu mode (staying in sync with clicking the `PaletteCard` previews above, while still hidden in `SLIDES` mode where `where` is non-empty).
- Make `choose_your_look` headline and footer explicitly invite picking a palette (`"Choose your window palette"`, `"Click a palette card above — or pick one below — to apply it right away. You can change it any time in Settings › Interface & HUD."`).
- Slightly strengthen the selected `PaletteCard` outline and checkmark badge (`3 px` outline, `9.5` radius badge).
- Extend `tests/guide_smoke.gd` to assert the setting row buttons appear and stay in sync with the preview cards.
Depends on: FIX.1889 (landed on main).
Constraints: Keep `SLIDES` mode free of interactive setting buttons; no comments in code.

Fact and owner: `src/runtime/hud/guide/guide_page_view.gd`, `src/runtime/hud/palette_card.gd`, `data/guide/pages.json`.

## Acceptance

- On `choose_your_look` during walk or `Game › Guide…`, the headline/footer clearly prompt picking a palette, the active `PaletteCard` is boldly outlined with a checkmark, and the `Palette` label + toggle buttons appear in the setting row below in sync with the cards.
- In `SLIDES` mode, no interactive setting buttons appear (only `"Change it in Settings › Interface & HUD › Palette"`).
- `tests/guide_smoke.gd`, `tests/test_guide_keys.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/guide_smoke.gd`
- `tests/test_guide_keys.py`
- `rented.sh gate fix/guide-palette-selector-1226 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-26 17:59 +01:00
Commit: fix/guide-palette-selector-1226 @ a7db695e62948af9705f51cdef9759f5311c763f
Implemented: Made the guide's `choose_your_look` palette selector obvious by keeping `preview_setting` in `GuidePageView._fill_setting()` (so the `Palette` label and synced toggle buttons appear below the preview cards in walk/menu mode, while remaining hidden in `SLIDES` mode), updating `choose_your_look` headline/footer copy, strengthening `PaletteCard`'s active outline/checkmark, and asserting card-to-row sync in `tests/guide_smoke.gd`.
Validation: PASS — independent review `be45c172` (PASS/land); `tools/quick_gate.sh --landing --add-test=guide_smoke.gd` PASSED on arch (4/4 Godot smokes incl. `guide_smoke`, 18/18 Python modules, `gdlint` 0 findings).
Next action: Coordinator lands `fix/guide-palette-selector-1226 @ a7db695e62948af9705f51cdef9759f5311c763f`.
Blockers / unverified: none

## Independent review 2026-12-26 · a7db695e6294 · indemma-reviewer (be45c172)

- reviewer: indemma-reviewer (be45c172)
- day: 2026-12-26
- sha: a7db695e6294
- verdict: land
- check: guide_smoke
- source: subagent be45c172-d4e4-479a-89be-6dd2ab140ab9
- recorded_by: unregistered
