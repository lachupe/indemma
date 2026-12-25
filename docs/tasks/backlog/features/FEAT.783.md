---
id: "FEAT.783"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/test_guide_keys.py and tests/guide_smoke.gd pass; guide_render.py builds Batch A + connecting.webp from shipped keys and captures"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/test_guide_keys.py and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing with guide_smoke.gd + user visual check of rendered sheets"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer (8dfbf7af)", "day": "2026-12-25", "sha": "cf5f0eb30b", "verdict": "land", "check": ["guide_smoke"], "source": "subagent 8dfbf7af-8699-4305-ba15-90fd67f69c6d", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "feat/guide-pipeline-1225@cf5f0eb30b"
worktree: "mume3d-guide-pipeline"
stage_note: "Ready for coordinator: reviewed PASS (cf5f0eb30b), rented.sh gate --landing PASSED (5/5 Godot smokes + 29/29 Python modules)"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-guide-pipeline", "branch": "feat/guide-pipeline-1225@cf5f0eb30b", "started": "2026-12-25T16:57:00Z"}
---

# FEAT.783 — Guide picture pipeline, Batch A redraws, and Connecting page
## Goal and scope

Request: User (2026-12-25): "Update the visuals too, please. Follow the idea, but propose updated visuals" and "and build the pipeline" (approving Option 1: git pipeline + Batch A 6 wrong diagrams + Connecting page, shown for a look before Batches B and C).
Outcome:
- Add `tools/guide_render.py` in git (parchment/ink-and-wash style using shipped `assets/fonts/` only, reading shipped keycaps from `data/config/system/keys.txt`).
- Extend `tools/guide_capture.gd` so one capture run produces the Westmarch UI shots needed for Batch A + `connecting.webp` (Settings > Connection & Proxy, target card, door bar, log/transcript, stat corner/peek).
- Add `tests/test_guide_keys.py` checking every key named in `data/guide/pages.json` is bound in `data/config/system/keys.txt` and every picture referenced exists.
- Add the *Connecting* page (`connecting`, `assets/guide/connecting.webp`) to chapter `setup` in `data/guide/pages.json`.
- Redraw Batch A (6 wrong diagrams): `keys_in_the_world.webp`, `prompting_keys.webp`, `words_and_commands.webp`, `the_stat_corner.webp`, `click_on_anyone.webp`, `doors.webp`, plus `connecting.webp`.
Depends on: FEAT.782 (merged into branch).
Constraints: ADR 0489 (shipped fonts & Westmarch palette), ADR 0534 (another client on localhost:4242 and MMapper `_` commands layer, both off by default), ADR 0556 (shipped keys). No comments in code; no absolute paths in committed files.

Fact and owner: `data/config/system/keys.txt` (shipped keys, `InputBindings`), `data/guide/pages.json` (`GuideBook`).

## Acceptance

- `tools/guide_render.py` runs standalone with repo fonts (`assets/fonts/`) and `data/config/system/keys.txt` (no scratch or `/usr/share/fonts` dependency) and builds Batch A + `connecting.webp`.
- `tools/guide_capture.gd` captures the Westmarch UI views needed for Batch A + `connecting.webp` in one run on `vast-3990x`.
- `data/guide/pages.json` includes the `connecting` page in chapter `setup` (before `help_the_map_grow`) covering built-in core, separate MMapper (host/port), another client on `localhost:4242`, and MMapper `_` commands.
- `tests/test_guide_keys.py` and `tests/guide_smoke.gd` pass.
- User inspects the rendered Batch A + `connecting.webp` sheets before Batches B and C.

## Validation

- `tests/test_guide_keys.py`
- `tests/guide_smoke.gd`
- `rented.sh gate feat/guide-pipeline-1225 --landing --add-test=guide_smoke.gd`

## Decisions and evidence

- 2026-12-25 (user): Approved Option 1 (git pipeline + Batch A + Connecting page, shown for a look before Batches B and C).
- 2026-12-25 (user): Use `~/mume/storage/rented/rented.sh` (`vast-3990x` / `vast-9950x`) for tests, gates, and screenshots.
- 2026-12-25 (user): Picked Variant C (Wandering Chronicler: pointed hat, beard, slate cloak, map scroll, glowing brass lantern on staff) as the guide mascot ("Go for 1").

## Handoff / resume

Updated: 2026-12-25 +01:00
Commit: feat/guide-pipeline-1225 @ cf5f0eb30b
Implemented: `tools/guide_canvas.py` (with Wandering Chronicler mascot), `tools/guide_render.py`, extended `tools/guide_capture.gd`, `tests/test_guide_keys.py`, `connecting` page in `data/guide/pages.json`, and 7 updated `.webp`s (Batch A + `connecting.webp` + `.import`).
Validation: `rented.sh gate feat/guide-pipeline-1225 --landing --add-test=guide_smoke.gd` PASSED on `vast-9950x` (5/5 Godot smokes including `guide_smoke`, 29/29 Python modules; gate record on arch); `ruff_check.py` and `gdlint_check.py` 0 findings; independent review PASS (`indemma-reviewer` 8dfbf7af).
Next action: coordinator lands `feat/guide-pipeline-1225` @ `cf5f0eb30b`; next stage is Batch B (remaining 9 UI/Settings captures).
Blockers / unverified: none

## Independent review 2026-12-25 · cf5f0eb30b · indemma-reviewer (8dfbf7af)

- reviewer: indemma-reviewer (8dfbf7af)
- day: 2026-12-25
- sha: cf5f0eb30b
- verdict: land
- check: guide_smoke
- source: subagent 8dfbf7af-8699-4305-ba15-90fd67f69c6d
- recorded_by: unregistered
