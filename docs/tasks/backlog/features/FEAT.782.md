---
id: "FEAT.782"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/guide_smoke.gd passes with 6 chapters, data question last, and corrected text"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/guide_smoke.gd"
deep_check: "quick_gate.sh --landing (text/asset-only guide update, no code change)"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer (b1b566e0)", "day": "2026-12-25", "sha": "c5ac18b00a", "verdict": "land", "check": ["guide_smoke"], "source": "subagent b1b566e0-dc02-46b0-896d-d6815c732362", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "feat/guide-text-1225@43a9ceb355"
worktree: "mume3d-guide-text"
stage_note: "Ready for coordinator: reviewed PASS (c5ac18b00a), merged origin/main (43a9ceb355), quick_gate --landing passed with guide_smoke"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-text", "branch": "feat/guide-text-1225@43a9ceb355", "started": "2026-12-25T14:33:26Z"}
---

# FEAT.782 — Guide text fixes, 6-chapter split, and unused pictures cleanup
## Goal and scope

Request: User (2026-12-25): "Check our current wizard, proof read the facts stated. Check for missing things, for things that changes, screenshots (or rather stylized images) that need updating. Make a plan, we will work on it slowly." Follow-up answers (2026-12-25): first launch keeps requiring all pages ("First time, yes. There were a few important selectors"); approved 6-chapter layout with the data question last ("1 ok").
Outcome: Step 1 of the newcomer guide update (<storage>/guide-update/PLAN.md): reorganize `data/guide/pages.json` into 6 chapters with `help_the_map_grow` last, fix wrong/overstated/stale text claims (including top-right gear menu and `Ctrl+L` Log/transcript switch), and delete 5 unused `.webp` pictures (and their `.import` files) from `assets/guide/`. Excludes new pages (connection page next), picture pipeline, and picture redraws.
Depends on: FEAT.780 (landed on main).
Constraints: ADR 0265 (Indemma owns the map seed, imported from MMapper), ADR 0440 (hollow trunk is a miniature), ADR 0498 (no seasons except snow), ADR 0556 (shipped keys). First launch keeps walking all pages.

Fact and owner: `data/guide/pages.json` (GuideBook, `src/runtime/hud/guide/guide_book.gd`).

## Acceptance

- `data/guide/pages.json` has 6 chapters (The world, Getting around, Your screen, Playing, Keys and client, Setting up) with `help_the_map_grow` as the last page.
- Wrong and overstated text claims are corrected (`the_action_panel`, `change_it_later`, `words_and_commands`, `keys_in_the_world`, `where_you_are`, `how_the_world_is_drawn`, `instances`, `land_light_weather`).
- The 5 unused pictures (`keep_your_own_client`, `quick_words`, `the_interface`, `through_mmapper`, `where_mumes_words_go`, `.webp` and `.webp.import`) are removed from `assets/guide/`, and every picture referenced by `pages.json` exists.
- `tests/guide_smoke.gd` passes, including walking to the data question at the end and finishing the walk cleanly.

## Validation

- `tests/guide_smoke.gd`
- `tools/quick_gate.sh --landing`

## Decisions and evidence

- 2026-12-25 (user): First launch still requires clicking through all pages so the player sees every selector ("First time, yes. There were a few important selectors").
- 2026-12-25 (user): Approved 6-chapter reorganization with the data question (`help_the_map_grow`) last ("1 ok").
- Audit and plan: `<storage>/guide-update/PLAN.md` and `<storage>/guide-update/HANDOVER.md`.

## Handoff / resume

Updated: 2026-12-25 +01:00
Commit: feat/guide-text-1225 @ c5ac18b00a
Implemented: 6-chapter split, data question moved last, text fixes in `data/guide/pages.json`, 5 unused pictures deleted.
Validation: `quick_gate.sh --landing --add-test=guide_smoke.gd` PASSED in 96 s (4/4 Godot smokes including `guide_smoke`, 13/13 Python modules); independent review PASS (`indemma-reviewer` b1b566e0).
Next action: coordinator lands `feat/guide-text-1225` @ `c5ac18b00a`; next step in guide update is the connection page.
Blockers / unverified: none

## Independent review 2026-12-25 · c5ac18b00a · indemma-reviewer (b1b566e0)

- reviewer: indemma-reviewer (b1b566e0)
- day: 2026-12-25
- sha: c5ac18b00a
- verdict: land
- check: guide_smoke
- source: subagent b1b566e0-dc02-46b0-896d-d6815c732362
- recorded_by: unregistered
