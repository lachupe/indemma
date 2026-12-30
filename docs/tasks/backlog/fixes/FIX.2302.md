---
id: "FIX.2302"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit Rivendell"
track: "House kit track"
verification: {"scenario": "Standalone gate survives a course with no surviving wall modules and retains its way and plan"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_side_city_stacked tests.test_city_ring"
deep_check: "Landing gate and baked town ring census after integration"
stage: "in-progress"
branch: "fix/rv-course-gate-30"
worktree: "mume3d-rv-course-gate-30"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-course-gate-30", "branch": "fix/rv-course-gate-30", "started": "2026-12-30T02:08:42Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
review: {"reviewer": "ringreview", "model": "gpt-6.3-astra", "day": "2026-12-30", "sha": "a5acef040a9f", "verdict": "land", "check": ["test_city_ring.py"], "source": "storage/topics/rv-outdoor-28/dec30/review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
---

# FIX.2302 — city_ring lay_course_ring: empty wall keys skip gate plan_rows, apart, gate_ways and standalone gate pieces
## Goal and scope

Request: Filed from House Kit Proofreader Pass 3B (`HKP-P3B-4`) per House kit worker (`bc410bdf`, msg `d4dd72b9ba0c`): file as a `FIX` ticket; no code edits before this evening's bake.
Outcome: Ensure `bake/side_pieces/city_ring.py:1080-1093` (`lay_course_ring()`) still emits non-empty `gate["pieces"]` and records `plan_rows[gate["edge"]]`, `apart[gate["edge"]]`, and `gate_ways[key]` when `keys` (surviving wall module keys on the course run) is empty. Exclusions: no code edits before this evening's bake.
Depends on: none
Constraints: Preserve existing gate assignment when `keys` is non-empty (nearest wall-piece key to gate midpoint).

Fact and owner: `town.ring_course` (owner `bake/side_pieces/city_ring.py:lay_course_ring`)

## Acceptance

- In `city_ring.lay_course_ring()`, when `not keys` on a course run, any gate with non-empty `gate["pieces"]` still emits those pieces under a course ring key, records `gate_ways[key] = gate["edge"]`, records `plan_rows[gate["edge"]] = gate["row"]`, and sets `apart[gate["edge"]] = key`.
- When `not keys` and `gate["pieces"]` is empty, `plan_rows[gate["edge"]]` is still not silently lost when `row["cut"]`/`row["cover_wall"]`/`row["hung"]` applies (or explicitly guarded if no piece exists to attach to).
- A unit test in `tests/test_city_ring.py` covers a course run whose wall pieces are all dropped while a gate has standalone `gate["pieces"]`.
- `tests/test_city_ring.py` and `tests/test_ring_gates_baked.py` pass.

## Validation

- Fast regression tests: `tests/test_city_ring.py`, `tests/test_ring_gates_baked.py`.
- Latent edge-case fix for short/cleared course segments; no Godot visual follow-up required unless a real world gate changes.

## Decisions and evidence

- Proofreader Pass 3B (`HKP-P3B-4`, `LOW`, `NEW`, recorded in `storage/topics/house-kit-proofread-1229/findings.md`): `bake/side_pieces/city_ring.py:1080-1093` executes `if not keys: continue` inside `for gate in run["gates"]:`, skipping `plan_rows[gate["edge"]] = gate["row"]`, `apart[gate["edge"]]`, `gate_ways[key]`, and non-empty `gate["pieces"]` whenever all wall pieces on that segment are dropped (e.g., `water_at`, `clear()`, or a gate spanning a 1-cell segment).
- `ring_course.read()` contains `L = 1.0` `stone`/`palisade` segments in `space:bree` (`bree-east`/`bree-west`), `space:the-grey-havens` (`forlond`), and `space:trail-in-the-camp`.
- Present on both `origin/main` (`146bda4fbd`) and `origin/integration/house-kit-bake-1229a` (`7f15ec2fcd`).
- Deferred until after this evening's bake per `bc410bdf` (`d4dd72b9ba0c`).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: none (filed for post-bake fix)
Implemented: none
Validation: unverified (filed only; no code changes)
Next action: fix and gate after this evening's bake
Blockers / unverified: deferred until after evening bake per bc410bdf d4dd72b9ba0c

## Independent review 2026-12-30 · a5acef040a9f · ringreview

- reviewer: ringreview
- model: gpt-6.3-astra
- day: 2026-12-30
- sha: a5acef040a9f
- verdict: land
- check: test_city_ring.py
- source: storage/topics/rv-outdoor-28/dec30/review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
