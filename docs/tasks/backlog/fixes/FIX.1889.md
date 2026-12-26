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
review: {"reviewer": "indemma-reviewer (d709c07a)", "day": "2026-12-26", "sha": "efa58a4e8662", "verdict": "land", "check": ["guide_smoke"], "source": "subagent d709c07a-6ef9-4598-bb6c-436573b5c161", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "fix/guide-fighting-keymap-1226@efa58a4e86620dae4a4732241fd871683f04186b"
worktree: "mume3d-guide-polish"
stage_note: "All user slide corrections re-rendered, reviewed (d709c07a PASS), and landing-gated"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-polish", "branch": "fix/guide-fighting-keymap-1226@efa58a4e86620dae4a4732241fd871683f04186b", "started": "2026-12-26T12:43:00Z"}
---

# FIX.1889 — Guide: focus fighting slide on core combat and remove help_with_keys slide
## Goal and scope

Request: User (2026-12-26) after reviewing the slides in-game:
- `fighting`: "Why focus on followers and ctrl+F buttons?"
- `help_with_keys`: "Also, do not focus on keymap and holding Alt"
- `logging_off`: "The wizard should tell basics. Also, this is not important for veterans, they are the focus group at the moment. We need to tell veterans, how to use this software, they know the game"
- `panels_and_the_map`: "double click on minimap is not important. Clicking on the main map is"
- `this_is_indemma`: "This is also a bald statement, not sure anyone pictured it exactly like this"
- `a_fresh_look` (`a_new_way_to_see.webp`): "THis is better, but the right screenshot is trange. Whats up with the scale?"
- `instances`: "This screenshot does not show an entrance. may be use west moria gate and moria"
- `words_and_commands`: "This slide needs to explain the different between Log and normal transcript"
- `the_action_panel` (`doors.webp`): "Place a ticket to refine quick actions too, but promise the following in the card. The game offers quick actions based on the context. call and say open next to doors, rescue a friend in a fight etc" (ticket filed as `FEAT.798`; left-click redefinition filed as `FEAT.797`).

Outcome:
- Remove `help_with_keys` and `logging_off` from `data/guide/pages.json`, `tools/guide_pages_c.py`, and `assets/guide/`.
- Rewrite and re-render `fighting`, `panels_and_the_map`, `words_and_commands`, `doors` (`the_action_panel`), `a_new_way_to_see` (`a_fresh_look`), and `instances` (West Gate of Moria `14967` + Inside Durin's Gate `34357` captured in `tools/guide_capture.gd`).
- Soften `this_is_indemma` headline to `"MUME in 3D, with your commands intact"`.
- Update `tests/test_guide_keys.py`.
Depends on: FEAT.790, FEAT.791, FEAT.792 (all landed on main).
Constraints: No comments in code; no absolute paths.

Fact and owner: `data/guide/pages.json` (`GuideBook`).

## Acceptance

- `help_with_keys` and `logging_off` are removed from `pages.json`, `tools/guide_pages_c.py`, and `assets/guide/`.
- `fighting`, `panels_and_the_map`, `words_and_commands`, `doors`, `a_new_way_to_see`, `instances`, and `this_is_indemma` reflect every user correction and are visually verified.
- `tests/test_guide_keys.py`, `tests/test_uid_check.py`, `tests/test_tools_conventions.py`, `ruff_check.py`, and `rented.sh gate --landing --add-test=guide_smoke.gd` pass.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate fix/guide-fighting-keymap-1226 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-26 (user): Do not focus on followers / `Ctrl+F` buttons on `fighting`, and do not focus on keymap and holding `Alt`.

## Handoff / resume

Updated: 2026-12-26 13:43 +01:00
Commit: fix/guide-fighting-keymap-1226 @ efa58a4e86620dae4a4732241fd871683f04186b
Implemented: Removed `help_with_keys` and `logging_off`; refocused `fighting`, `panels_and_the_map`, `words_and_commands`, `doors` (`the_action_panel`), `a_new_way_to_see` (`a_fresh_look`), `instances` (West Gate of Moria `14967` + Inside Durin's Gate `34357`), and `this_is_indemma` headline. All 6 updated `.webp` slides re-rendered from fresh Forward+ captures and visually inspected.
Validation: PASS — independent review `d709c07a` (PASS/land); `ruff_check.py` (0 findings); `rented.sh gate fix/guide-fighting-keymap-1226 --landing --add-test=guide_smoke.gd` PASSED (5/5 Godot smokes including `guide_smoke`, 29/29 Python modules; gate record on arch).
Next action: Coordinator lands `fix/guide-fighting-keymap-1226 @ efa58a4e86620dae4a4732241fd871683f04186b`.
Blockers / unverified: none

## Independent review 2026-12-26 · efa58a4e8662 · indemma-reviewer (d709c07a)

- reviewer: indemma-reviewer (d709c07a)
- day: 2026-12-26
- sha: efa58a4e8662
- verdict: land
- check: guide_smoke
- source: subagent d709c07a-6ef9-4598-bb6c-436573b5c161
- recorded_by: unregistered
