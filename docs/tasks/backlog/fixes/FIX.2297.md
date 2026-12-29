---
id: "FIX.2297"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit partner"
verification: {"test": "Hermit's Shack shutter protrudes past frame, shack roof hulls wind outward, pier_barrier PALE rails stop inside end posts"}
topic_plan: "self"
fast_check: "test_havens_shacks.py, test_havens_quays.py"
deep_check: "quick_gate.sh --landing"
review: {"reviewer": "a18f8804", "model": "gemini-neon", "day": "2026-12-29", "sha": "b53d6fccd444", "verdict": "land", "check": ["test_havens_shacks.py", "test_havens_quays.py", "test_model_stand_ins.py"], "source": "storage/topics/house-kit-proofread-1229/review-FIX.2297-da1a95f0e4.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "House kit partner"]
stage: "handed-over"
branch: "fix/havens-shacks-quays-1229@b53d6fccd44485d10c7b9262cacf9b87dd6925d3"
worktree: "mume3d-hk-partner"
stage_note: "gate passed; review LAND; handed to bc410bdf"
assignment: {"session": "85466093-9a85-4a40-b4b0-d794dca78c4d", "name": "House kit partner", "machine": "archalpha", "worktree": "mume3d-hk-partner", "branch": "fix/havens-shacks-quays-1229@b53d6fccd44485d10c7b9262cacf9b87dd6925d3", "started": "2026-12-29T11:21:15Z"}
---

# FIX.2297 — Grey Havens: Hermit's Shack shutter and pier barrier Z-fighting, shack roof hull winding
## Goal and scope

Request: Grey Havens Codex (`01a2ba48-15a0-7892-b09f-ea0ded9eaa7f`, msg `05940d572c68`) handed `HKP-S10-2,3,4,6` to House kit partner.
Outcome: Fix `HKP-S10-3` (`havens_shacks.py` coplanar shutter/frame face), `HKP-S10-4` (`havens_quays.py` pier barrier rail ends coplanar with end posts), and `HKP-S10-6` (`havens_shacks.py` `_prism()` outward face winding), plus regenerate `data/house_kit/shack_crowns.json` and `assets/house_parts/havens_harbour/pier-barrier.glb`. Excludes `HKP-S10-2` (held for `1229a` `havens_small.py` refresh) and `HKP-S10-1`/`FIX.2282`.
Depends on: none.
Constraints: Preserve overall `pier-barrier.glb` bounding box matching `imported_pieces.json` and preserve `shack_crowns.json` crown layout.

Fact and owner: `havens_shacks.py` and `havens_quays.py` (Grey Havens, handed to House kit partner).

## Acceptance

- In `data/house_kit/shack_crowns.json`, `south/win_shutter` protrudes beyond `south/win_frame`'s outer `+Z` face (`shutter_z_max > frame_z_max + 0.01`, no coplanar Z-fighting).
- Every `hull` face in `data/house_kit/shack_crowns.json` (and `data/house_kit/shack_roofs.json` if it has hulls) winds outward (`normal.dot(mid - centre) > 0`).
- In `assets/house_parts/havens_harbour/pier-barrier.glb`, horizontal `PALE` rail vertices stop at `abs(x) <= 1.1` inside the `WOOD` end posts while overall barrier bounding box stays unchanged.

## Validation

Named checks: test_havens_shacks.py, test_havens_quays.py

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

## Independent review 2026-12-29 · b53d6fccd444 · a18f8804

- reviewer: a18f8804
- model: gemini-neon
- day: 2026-12-29
- sha: b53d6fccd444
- verdict: land
- check: test_havens_shacks.py, test_havens_quays.py, test_model_stand_ins.py
- source: storage/topics/house-kit-proofread-1229/review-FIX.2297-da1a95f0e4.md
- recorded_by: unregistered
