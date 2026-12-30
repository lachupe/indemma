---
id: "FIX.2300"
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
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "fix/bugfixing-bake-1230a", "started": "2026-12-30T07:44:46Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "2816cdbda344", "verdict": "land", "check": ["test_city_ring.py"], "source": "storage/topics/bugfixing-1230/review-301.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2300 — city_ring lay_side: front early return skips gate spans, way_spans and concealed gate_cover
## Goal and scope

Request: Filed from House Kit Proofreader Pass 3B (`HKP-P3B-2`) per House kit worker (`bc410bdf`, msg `d4dd72b9ba0c`): file as a `FIX` ticket naming a concrete room and side; no code edits before this evening's bake.
Outcome: Make `row.get("front")` in `bake/side_pieces/city_ring.py:lay_side()` consistent with its detour geometry — either skip the line-`1361` gate-cut / gate-model / `hidden_gap` block when `row.get("front")` detours behind the building (matching `COURSE` at lines `1342-1346`), or if any `front` side must cut/cover a gate, honor `spans`, `way_spans()`, `row["gate_cover"]`, and `row["bridge_held"]`. Exclusions: no code edits before this evening's bake.
Depends on: none
Constraints: Preserve the building-detour ring rule (the ring wraps behind a building front, never cutting across the doorway between town and building).

Fact and owner: `way.side_opening` (owner `bake/edges/way_opening.py:fitted_leaf`), `town.ring_course` (owner `bake/side_pieces/city_ring.py:lay_course_ring`)

## Acceptance

- When `row.get("front")` is set in `city_ring.lay_side()`, `row["cut"]`, `gate_model`, `hidden_gap` (`row["gate_cover"]`), and the laid wall pieces agree with each other (matching `COURSE` at `city_ring.py:1342-1346` when detouring behind the building, so `12855:east` and `18798:north` do not claim a `course:city` wall cut across the doorway line).
- If any `front` case keeps a gate cut, it lays `spans` (not `[(lo, hi)]`), applies `way_spans()` for `LOW_WALL`, records `row["gate_cover"]` when `hidden_gap` is set, and preserves `row["bridge_held"]`.
- Regression unit tests in `tests/test_city_ring.py` cover both `palisade` + `concealed` + `front` and `stone` / `low_wall` + `front`.
- `tests/test_city_ring.py` and `tests/test_ring_gates_baked.py` pass.

## Validation

- Fast regression tests: `tests/test_city_ring.py`, `tests/test_ring_gates_baked.py`.
- Re-check shipped `data/world/ways.json.gz` for `12855:east|12858:west` and `18796:south|18798:north` after the post-bake rebuild.

## Decisions and evidence

- Proofreader Pass 3B (`HKP-P3B-2`, `MEDIUM`, `NEW`, recorded in `storage/topics/house-kit-proofread-1229/findings.md`): in `bake/side_pieces/city_ring.py:1361-1380, 1420-1426`, `lay_side()` runs the non-`COURSE` gate block (setting `row["cut"]`, `spans`, `hidden_gap`, and potentially appending a `gate_model` `kit_door` at `off`) *before* `if row.get("front"):` (`1420-1426`), which detours the ring behind the building (`far = row["out"] * (OUT * k + row["front"][2])`) with continuous `course()` along `[(lo, hi)]` and returns early, bypassing `spans`, `way_spans()`, `row["gate_cover"]`, and `row["bridge_held"]`. Contrast `COURSE` at lines `1342-1346`, which handles `row.get("front")` *before* setting `row["cut"]`.
- Concrete verified live rooms and sides (verified in shipped `data/world/side_pieces.bin` and `data/world/ways.json.gz`):
  - `space:a-small-encampment` room `12855` side `east` (`12855:east|12858:west`, `palisade`, `ring:town/12855#0`, `front = Hut_Round_Hide.glb`, `HIDDEN` / `concealed`): shipped `ways.json.gz` tags face `a` (`12855:east`) with `wall: "course:city"` (from `row["cut"]`) while dropping `row["gate_cover"]` (leaving `cover: {"of": "leaf"}`) even though the palisade wraps behind the hut at `far`.
  - `space:inside-a-dobac-hold` room `18798` side `north` (`18796:south|18798:north`, `palisade`, `ring:town/18798#0`, `front = Dunland_Round_House.glb`, `HIDDEN` / `concealed`): identical live mismatch on face `b` (`18798:north`).
  - Latent on `low_wall` (`space:antti-s-summer-cottage-near-warrens` `113232:south`, `113267:north`, currently `laid=0`) and any `stone`/`ruined`/`low_wall` `front` way (reproduced synthetically with `stone` + `concealed` + `front` and `low_wall` + `front`).
- Present on both `origin/main` (`146bda4fbd`) and `origin/integration/house-kit-bake-1229a` (`7f15ec2fcd`).
- Deferred until after this evening's bake per `bc410bdf` (`d4dd72b9ba0c`).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: none (filed for post-bake fix)
Implemented: none
Validation: unverified (filed only; no code changes)
Next action: fix and gate after this evening's bake
Blockers / unverified: deferred until after evening bake per bc410bdf d4dd72b9ba0c

## Independent review 2026-12-30 · 5a69a9e63b8a · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 5a69a9e63b8a
- verdict: land
- check: test_city_ring.py
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · 2816cdbda344 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 2816cdbda344
- verdict: land
- check: test_city_ring.py
- source: storage/topics/bugfixing-1230/review-301.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
