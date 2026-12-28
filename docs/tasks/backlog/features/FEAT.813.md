---
id: "FEAT.813"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Map edits: rock overhang 111518, Animal Pen 8343"
verification: {"scenario": "Pictures of 111518 from the south edge and from the valley 111657 show a rugged slab jutting over a clear drop"}
topic_plan: "self"
fast_check: "tests/exact_hand_smoke.gd, tests/test_overlay_check.py"
deep_check: "pictures of 111518 and 111657 after the next bake"
review: {"reviewer": "indemma-reviewer-ac171a76", "model": "opus", "day": "2026-12-28", "sha": "30a16fe59c72", "verdict": "land", "check": ["test_hand_parity.py", "exact_hand_smoke"], "source": "review-941-pen-land.md", "topic": {}, "recorded_by": "6403b04e-c62a-49a2-ae8c-4093629084d1"}
implementers: ["6403b04e-c62a-49a2-ae8c-4093629084d1", "Map edits: rock overhang 111518, Animal Pen 8343"]
stage: "handed-over"
branch: "claude/mapedit-rock-1227-6ebb1b"
worktree: "dreamy-mclean-8271e7"
stage_note: "0af6d208f8: gate passed, reviewed LAND, handed to Bake (68431a908dfa); pictures after the bake"
assignment: {"session": "6403b04e-c62a-49a2-ae8c-4093629084d1", "name": "Map edits: rock overhang 111518, Animal Pen 8343", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "dreamy-mclean-8271e7", "branch": "claude/mapedit-rock-1227-6ebb1b", "started": "2026-12-27T19:43:10Z"}
---

# FEAT.813 — An overhanging rock slab form, for a ledge that juts over a drop
## Goal and scope

Request: MAPEDIT.1342 (the user, 2026-12-01, at 111518 Precarious Overhang): "a rugged slab of rock juts to the north and hangs above a charred valley above??? Is it above me?"
Outcome: an existing rock model can be let into a drop's edge by a hand line, so it overhangs. The land grid itself cannot overhang. No new model, no general rule.
Depends on: MAPEDIT.1342 (the room it is for).
Constraints: ADR 0210 (exact hand lines), ADR 0212 (one owner).

Fact and owner: the exact hand line's fields, src/shared/map/overlay_schema.gd exact_hand_error() and its twin bake/layout_py/overlay_check.py.

## Acceptance

- From the south edge of 111518 and from the valley 111657, a rugged slab juts out over a clear drop.
- A hand line on a side may stand its item under the floor, by the item's own height at the most; lines already written read as before.

## Validation

Fast: tests/exact_hand_smoke.gd, tests/test_overlay_check.py. Deep: pictures of 111518 and 111657 after the next bake.

## Decisions and evidence

- The model is the town pack's flat rock (NatureKit `rock_ledge`, 19.6 wide), drawn smaller (4.4 high, 13.7 wide), as `overhang_rock_ledge`.
- `up` of a wall line may be below 0. Nothing else in the exact line changes.

## Handoff / resume

Branch claude/mapedit-rock-1227-6ebb1b.

## Note 2026-12-27

From MAPEDIT.1342 (111518): the words ask for a rugged slab of rock hanging over the charred valley to the south; no rock form overhangs, and the ground falls only gently there.

## Independent review 2026-12-27 · 2d566aa76cb0 · indemma-reviewer-a3ae2d44

- reviewer: indemma-reviewer-a3ae2d44
- model: opus
- day: 2026-12-27
- sha: 2d566aa76cb0
- verdict: land
- check: test_hand_parity.py, exact_hand_smoke
- remaining: pictures of 111518 after the next bake
- source: side-session notes: review-1342-941-813.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## Independent review 2026-12-28 · 98fd3333d699 · indemma-reviewer-ac171a76

- reviewer: indemma-reviewer-ac171a76
- model: opus
- day: 2026-12-28
- sha: 98fd3333d699
- verdict: land
- check: test_hand_parity.py, exact_hand_smoke
- source: review-941-pen-land.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## Independent review 2026-12-28 · 30a16fe59c72 · indemma-reviewer-ac171a76

- reviewer: indemma-reviewer-ac171a76
- model: opus
- day: 2026-12-28
- sha: 30a16fe59c72
- verdict: land
- check: test_hand_parity.py, exact_hand_smoke
- source: review-941-pen-land.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1
