---
id: "FIX.2307"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "The named Python tests are red before and green after"}
topic_plan: "self"
fast_check: "tests/test_code_ran.py tests/test_city_ring.py tests/test_entrance_fronts.py"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/bugfixing-bake-1230a"
worktree: "mume3d-bf-2300"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "fix/bugfixing-bake-1230a", "started": "2026-12-30T07:45:06Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "2816cdbda344", "verdict": "land", "check": ["test_entrance_fronts.py"], "source": "storage/topics/bugfixing-1230/review-301.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2307 — entrance_fronts ways_of: skip gem-fronted ways instead of seating/carving pads
## Goal and scope

Request: Filed from House Kit Proofreader Pass 3D (`HKP-P3D-1`) per House kit worker (`bc410bdf`, msg `369a2b895952`): defer until after this evening's bake because it moves land at five entrances and nobody has looked at them yet; file as a `FIX` ticket naming all five rooms.
Outcome: Make `bake/planes/entrance_fronts.py:150` (`ways_of()`) skip gem-fronted portals (`p.get("gem") and not p.get("piece")`, matching `drawn_none()` at line `232`) so live gems (`laid=True, drawn=True`) do not leak into `mouth_seats.json["entrances"]`, `extra_fronts()`, `buildings`/`laid` terrain pads, or `local_space_root.gd:86` preloads. Exclusions: no code edits before this evening's bake; gems that fail fit check and are restored by `gem_fronts.after_fit()` (which deletes `p["gem"]` and restores `p["piece"]`) must continue to work as before.
Depends on: none
Constraints: Preserve fallback entrance seating for gems whose fit check fails and is restored via `gem_fronts.restore()` / `after_fit()`.

Fact and owner: `wayin.model` (owner `bake/planes/entrance_fronts.py`), `wayin.drawn` (owner `bake/planes/mouth_choice.py:drawn_table`)

## Acceptance

- `entrance_fronts.ways_of()` skips portals where `p.get("gem") and not p.get("piece")` (consistent with `drawn_none()` at line `232`).
- None of the five live gem-fronted entrances (`87:east`, `8345:west`, `11446:north`, `116704:east`, `117336:west`) appear in `mouth_seats.json["entrances"]`, `mouth_seats.json["entrance_unseated"]`, `mouth_seats.json["buildings"]`, or `mouth_seats.json["laid"]`, and `117336:west` (`gem.run-down-mill`) no longer carves an 89-point tower pad on `fine` terrain.
- Restored failed gems (`gem_fronts.restore()` / `after_fit()`, where `p["gem"]` is removed) are still included by `ways_of()`.
- Regression tests added in `tests/test_entrance_fronts.py`, and `tests/test_entrance_fronts.py`, `tests/test_gem_fronts.py`, and `tests/test_building_fronts.py` pass.

## Validation

- Fast regression tests: `tests/test_entrance_fronts.py`, `tests/test_gem_fronts.py`, `tests/test_building_fronts.py`.
- Visual/land follow-up after post-bake rebuild: inspect the five gem entrances (`87:east` `gem.dwarven-guard-tower`, `8345:west` `gem.goblin-town`, `11446:north` `gem.minhiriath-castle`, `116704:east` `gem.fornost-ruins`, `117336:west` `gem.run-down-mill`) because removing the spurious `117336:west` tower pad (`cut_most=1.67`, `fill_most=0.17`) moves land there.

## Decisions and evidence

- Proofreader Pass 3D (`HKP-P3D-1`, `MEDIUM`, `NEW`, `storage/topics/house-kit-proofread-1229/findings.md`): `gem_fronts.apply()` blanks `p["piece"] = ""` and sets `p["gem"] = gem_id` while leaving `entrance_model`/`entrance_piece` intact for failed-fit fallback; `entrance_fronts.ways_of()` (`line 150`) filters `p.get("model")` but not `p.get("gem")`.
- All five affected live entrances verified in `data/world/surface.json` and `data/world/mouth_seats.json` (all five have `laid=True, drawn=True` in `surface.json` and `drawn: {"drawn": "none", "why": "a gem is its front"}` in `mouth_seats.json`):
  1. `87:east` (`gem.dwarven-guard-tower`, `space:hall-of-heroes-2`) — leaked `entrances: ks2_tower_small_elven`, `entrance_unseated`.
  2. `8345:west` (`gem.goblin-town`, `space:goblin-town`) — leaked `entrances: entrance_cave_door` (mouth path).
  3. `11446:north` (`gem.minhiriath-castle`, `space:the-entrance-hall-3`) — leaked `entrances: houses_small_cabin`, `entrance_unseated`.
  4. `116704:east` (`gem.fornost-ruins`, `space:a-space-in-fornost-1`) — leaked `entrances: stair_passageway_ruin`, `entrance_unseated`.
  5. `117336:west` (`gem.run-down-mill`, `space:inside-a-run-down-mill`) — leaked `entrances: entrance_stone_watchtower`, carved and levelled an 89-point 5x5 tower pad on `fine` (`buildings: {piece: "tower", width: 5, depth: 5, slid: -6, fill_most: 0.17, cut_most: 1.67, laid: True}`, `laid: 1932:4561-4562 .. 1937:4561-4564`).
- Deferred until after this evening's bake per `bc410bdf` (`369a2b895952`).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: none (filed for post-bake fix)
Implemented: none
Validation: unverified (filed only; no code changes)
Next action: fix, gate, and visually check the five gem entrances after this evening's bake
Blockers / unverified: deferred until after evening bake per bc410bdf 369a2b895952

## Independent review 2026-12-30 · 5a69a9e63b8a · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 5a69a9e63b8a
- verdict: land
- check: test_entrance_fronts.py
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · 2816cdbda344 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 2816cdbda344
- verdict: land
- check: test_entrance_fronts.py
- source: storage/topics/bugfixing-1230/review-301.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
