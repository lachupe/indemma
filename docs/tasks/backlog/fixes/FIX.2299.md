---
id: "FIX.2299"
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
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "fix/bugfixing-bake-1230a", "started": "2026-12-30T07:44:53Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "2816cdbda344", "verdict": "land", "check": ["test_code_ran.py"], "source": "storage/topics/bugfixing-1230/review-301.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2299 — city_ring: _KIT_FILES and _ASSEMBLY_FILES globals bypass code_ran.memo
## Goal and scope

Request: Filed from House Kit Proofreader Pass 3B (`HKP-P3B-1`) per House kit worker (`bc410bdf`, msg `d4dd72b9ba0c`): file as a `FIX` ticket; no code edits before this evening's bake.
Outcome: Replace module-level `None` globals `_KIT_FILES` and `_ASSEMBLY_FILES` in `bake/side_pieces/city_ring.py` with `@code_ran.memo()` (or clear via `code_ran`), and extend `tests/test_code_ran.py` `memo_sites()` (or add a dedicated test) so `None`-initialized `global` caches in `bake/` cannot bypass `code_ran`. Exclusions: no code edits before this evening's bake.
Depends on: none
Constraints: Preserve `code_ran` dependency tracking across spans/keys (`tests/test_code_ran.py`) and existing `city_ring` / `gate_assembly` behaviour.

Fact and owner: `town.gate_assembly` (owner `bake/inputs/gate_assembly.py:read`), `settlement.palisade_run` (owner `bake/side_pieces/city_ring.py:palisade_runs`)

## Acceptance

- `kit_ring_files()` and `assembly_files()` in `bake/side_pieces/city_ring.py:131-132, 146-165` no longer memoize into bare module-level `None` globals (`_KIT_FILES`, `_ASSEMBLY_FILES`); both are tracked by `code_ran` via `@code_ran.memo()` (or equivalent `code_ran` clearing) so cache hits still report `curtain_records()` (`data/props/imported_pieces.json`), `gate_assembly.files()` (`data/props/gate_assembly.json`), and `town_hedge.files()` (`data/overlays/layout_hand.json`).
- `tests/test_code_ran.py` detects `None`-initialized `global` caches in `bake/` so this pattern cannot silently slip past `memo_sites()`.
- `tests/test_code_ran.py`, `tests/test_gate_assembly.py`, and `tests/test_city_ring.py` pass.

## Validation

- Fast regression tests: `tests/test_code_ran.py`, `tests/test_gate_assembly.py`, `tests/test_city_ring.py`.
- Bake-only `code_ran` dependency tracking fix; no Godot visual follow-up required.

## Decisions and evidence

- Proofreader Pass 3B (`HKP-P3B-1`, `MEDIUM`, `NEW`, recorded in `storage/topics/house-kit-proofread-1229/findings.md`): `tests/test_code_ran.py:799-832` (`memo_sites()`) only scans for empty `{}`, `[]`, `set()`, `dict()`, `list()` literals, so `_KIT_FILES = None` and `_ASSEMBLY_FILES = None` reassigned via `global` slip past the check. `code_ran._MEMOS` lists `['palisade_runs', '_west_index']` from `city_ring.py`, omitting `kit_ring_files` and `assembly_files`.
- Present on both `origin/main` (`146bda4fbd`) and `origin/integration/house-kit-bake-1229a` (`7f15ec2fcd`).
- Deferred until after this evening's bake per `bc410bdf` (`d4dd72b9ba0c`).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: none (filed for post-bake fix)
Implemented: none
Validation: unverified (filed only; no code changes)
Next action: fix and gate after this evening's bake
Blockers / unverified: deferred until after evening bake per bc410bdf d4dd72b9ba0c

## Independent review 2026-12-30 · 2816cdbda344 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 2816cdbda344
- verdict: land
- check: test_code_ran.py
- source: storage/topics/bugfixing-1230/review-301.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
