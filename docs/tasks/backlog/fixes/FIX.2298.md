---
id: "FIX.2298"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Harlond load_havens_data includes 119419 and 1695, add_green emits flowers above quay_top, LOD tri counts stay in budget, zero GLBs modified"}
topic_plan: "self"
fast_check: "test_havens_small_landmarks.py"
deep_check: "bc410bdf rebuilds havens_*.glb after merge"
landed: "4f432f7269d8 2026-12-29"
landed_work: "4f432f7269d8"
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "House kit partner", "unassigned"]
review: {"reviewer": "closing-review-1230", "day": "2026-12-30", "sha": "39ef2040aa13", "verdict": "land", "check": ["test_havens_small_landmarks.py"], "source": "<storage>/topics/house-kit-tickets-1229/closing-review-2.md", "landed": "4f432f7269d8 2026-12-29", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
closed: "2026-12-30"
---

# FIX.2298 — Harlond small icon: restore Vineyard Home planted flower and garden beds
## Goal and scope

Request: Grey Havens (`01a2ba48`, msg `05940d572c68`) handed `HKP-S10-2` to House kit partner; `bc410bdf` (`1d8fcc8a8a95`) asked for source-only change off `integration/house-kit-bake-1229a` without `havens_*.glb`.
Outcome: Restore planted flower and garden beds for rooms `119419` and `1695` (moved into `space:the-vineyard-home` by `MAPEDIT.1563`) inside `havens_small.load_havens_data()` without including child `legendhome` rooms in `read_halls()`. Excludes regenerating `havens_*.glb` (`bc410bdf` rebuilds once after merge).
Depends on: `integration/house-kit-bake-1229a`.
Constraints: Keep triangle counts within `LOD0_LIMIT`/`LOD1_LIMIT`/`LOD2_LIMIT` and do not touch any `.glb`.

Fact and owner: `tools/house_lab/havens_small.py` (Grey Havens, handed to House kit partner).

## Acceptance

- All 3 `PLANTED` rooms (`119419`, `1695`, `1698`) appear in `load_havens_data(WORLD, "harlond")["rooms"]` with `ground_at() == spec["quay_top"]` for `119419` and `1695`.
- `add_green()` emits `FLOWERS`-coloured vertices above `spec["quay_top"]`.
- `build_lod(data, lod).tri_count()` stays within `LOD0_LIMIT`, `LOD1_LIMIT`, and `LOD2_LIMIT`.
- Only `tools/house_lab/havens_small.py` and `tests/test_havens_small_landmarks.py` change (zero `.glb` files modified).

## Validation

Named checks: test_havens_small_landmarks.py

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-29 · 4f432f7269d8 · 6e4edd69

- reviewer: 6e4edd69
- model: gemini-neon
- day: 2026-12-29
- sha: 4f432f7269d8
- verdict: land
- check: test_havens_small_landmarks.py
- remaining: bc410bdf rebuilds havens_*.glb after merge
- source: storage/topics/house-kit-proofread-1229/review-FIX.2298-4f432f7269.md
- recorded_by: unregistered

## Independent review 2026-12-30 · 39ef2040aa13 · closing-review-1230

- reviewer: closing-review-1230
- day: 2026-12-30
- sha: 39ef2040aa13
- verdict: land
- check: test_havens_small_landmarks.py
- source: <storage>/topics/house-kit-tickets-1229/closing-review-2.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c
