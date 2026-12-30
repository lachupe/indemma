---
id: "FIX.2303"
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
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "fix/bugfixing-bake-1230a", "started": "2026-12-30T07:45:00Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "2816cdbda344", "verdict": "land", "check": ["test_code_ran.py", "test_building_size.py"], "source": "storage/topics/bugfixing-1230/review-301.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2303 — building_size and side_kits: module-level dict caches passed to glb.measure bypass memo_sites
## Goal and scope

Request: Filed from House Kit Proofreader Pass 3B (`HKP-P3B-5`) per House kit worker (`bc410bdf`, msg `d4dd72b9ba0c`): file as a `FIX` ticket; no code edits before this evening's bake.
Outcome: Route `BOUNDS` (`bake/planes/building_size.py:106, 118`) and `_BOXES` / `_SHORT` (`bake/side_pieces/side_kits.py:122-123, 169, 196`) through `@code_ran.memo()` (or clear/record them via `code_ran` while preserving `bake/side_pieces/side_frames.py:965-966` worker replay), and update `tests/test_code_ran.py` so module-level cache dicts mutated inside helper calls cannot bypass `memo_sites()`. Exclusions: no code edits before this evening's bake.
Depends on: none
Constraints: Preserve `side_frames.py:965-966` replay of worker `models` into `side_kits._BOXES` / `_SHORT` and keep `tests/test_building_size.py` green.

Fact and owner: `building.size` (owner `bake/planes/building_size.py:near_size`), `kit.panel_fit` (owner `bake/side_pieces/side_kits.py:laid_width`)

## Acceptance

- `BOUNDS` in `bake/planes/building_size.py` and `_BOXES` / `_SHORT` in `bake/side_pieces/side_kits.py` no longer hide `glb.measure()` / `glb.measure_corners()` cache hits from `code_ran` (cache hits still track `_scene_size()`, `node_matrix()`, and `glb.container_json()` or are cleared/replayed through `code_ran`).
- `side_frames.py:965-966` worker `models` replay continues to work cleanly with the updated cache design.
- `tests/test_code_ran.py` catches module-level empty dicts passed into mutating helper functions like `glb.measure()` / `glb.measure_corners()` (or those dicts are removed/registered).
- `tests/test_code_ran.py`, `tests/test_building_size.py`, and `tests/test_side_kits.py` pass.

## Validation

- Fast regression tests: `tests/test_code_ran.py`, `tests/test_building_size.py`, `tests/test_side_kits.py`.
- Bake-only `code_ran` tracking fix; no Godot visual follow-up required.

## Decisions and evidence

- Proofreader Pass 3B (`HKP-P3B-5`, `LOW`, `NEW`, recorded in `storage/topics/house-kit-proofread-1229/findings.md`): `building_size.py:106, 118` defines `BOUNDS = {}` and passes it to `glb.measure(path, path, BOUNDS, _scene_size)` (`bake/shared/glb.py:54-61`); `side_kits.py:122-123, 169, 196` uses the same `glb.measure` / `glb.measure_corners` pattern with `_BOXES` and `_SHORT` (neither listed in `STATE_NOT_MEMOS`). Because the dict mutation happens inside `glb.py`, `tests/test_code_ran.py:799-832` (`memo_sites()`) returns `[]`. On cache hits in later `code_ran` spans, `glb.measure()` still executes `open(path, "rb")` but skips `_scene_size()`, `node_matrix()`, and `glb.container_json()`, hiding those functions from `code_ran`'s code channel.
- Verified directly with `test_code_ran.memo_sites()` logic (`named empty: {'BOUNDS': 106} memo_sites found: []`).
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
- check: test_code_ran.py, test_building_size.py
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · 2816cdbda344 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 2816cdbda344
- verdict: land
- check: test_code_ran.py, test_building_size.py
- source: storage/topics/bugfixing-1230/review-301.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-30

30 Dec, Bugfixing: joined with BAKE.240 on fix/bugfixing-bake-1230b @ b612c06f1b602db6550caaf0bd288331dc110a33 (a model is opened once, later records still name the file); review 306 LAND, gate 59 modules passed, needs a bake; in the queue for the bake of 30 Dec 22:00.
