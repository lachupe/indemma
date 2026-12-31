---
id: "MAPEDIT.1813"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"visual": "From both banks and both bridges one stretch of water is seen with the workshops on both sides, and nothing overlaps", "scenario": "The four ways between the banks and the water meet and every other way leads where it did"}
topic_plan: "self"
fast_check: "tests.test_specs_apply"
deep_check: "place_by_hand.py check on the applied spec; routes, overlaps and rock looks in memory"
review: {"reviewer": "edhil_c2_review", "model": "Codex GPT-6.3 high", "day": "2026-12-30", "sha": "5a45d561bf11", "verdict": "land", "check": ["test_specs_apply.py", "test_hand_exits_meet.py", "test_cave_shell_corners.py", "open_rock_sights_smoke"], "source": "storage/topics/edhil-1230/c2-independent.md and storage/jobs/joined-gate-edhil.log", "topic": {}, "recorded_by": "01a2c13c-3375-7841-aaf7-c541898cc20f"}
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "mume-e7"]
stage: "handed-over"
branch: "mapedit/edhil-workshops@5a45d561bf"
worktree: "mume3d-edhil-workshops"
stage_note: "Lands only inside the joined branch mapedit/edhil-workshops with MAPEDIT.1813, FIX.2401, FIX.2408 and FIX.2412, in the next normal package. Reviewed: land. Gate passed, handover_check ok. The look in the game after the bake is still open."
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-edhil-workshops", "branch": "mapedit/edhil-workshops@5a45d561bf", "started": "2026-12-30T21:45:25Z"}
---

# MAPEDIT.1813 — Ost-in-Edhil: the workshops stand on both banks of the water (13359 to 13374 five cells south, one storey up)

## Request

Request: 2026-12-30, in the Ost-in-Edhil worker's chat, the user was asked "Do you agree to that workshop move, on condition that the lid can be
opened?" and answered "Yes, this looks like exactly the right solution". Assigned by the topic's architect (docs/plan/ost-in-edhil.md, C2).
Expected result: from either bank and from both silver bridges the player sees one stretch of water with the workshops on both sides, the
water two dry steps under the banks. Every way leads where it did.
Not in it: the dry steps, opened sides of banks and bridges, the long hidden flight, the forge and the waterfall.
Depends on: FIX.2401 (the rock opens over the water) and FIX.2412 (the game draws the other storey). All land in one package.
Constraints: ADR 0610; the user's place of 13381 and 13385 (FIX.78) stays; the grotto 13385 keeps its one way in; only a normal bake.

Rooms (space:ost-in-edhil; place in cells, floor in metres over the storey 0):

| Room | Name | Before (E, N, storey, floor) | After | Size |
|---|---|---|---|---|
| 13359 | Artisan Works | 280, -197, 0, 0 | 280, -202, 1, 4.6 | 1 x 1 |
| 13360 | Candescence Hall | 281, -197, 0, 0 | 281, -202, 1, 4.6 | 1 x 1 |
| 13361 | Gilded Suspension Bridge | 282, -197, 0, 0 | 282, -202, 1, 4.6 | 1 x 1 |
| 13362 | Coruscate Hall | 283, -197, 0, 0 | 283, -202, 1, 4.6 | 1 x 1 |
| 13363 | Gemstone Works | 284, -197, 0, 0 | 284, -202, 1, 4.6 | 1 x 1 |
| 13364 | Coruscate Hall Steps | 283, -196, 0, 0 | 283, -201, 1, 4.6 | 1 x 1 |
| 13365 | Coruscate Hall | 283, -195, 0, 0 | 283, -200, 1, 4.6 | 1 x 1 |
| 13366 | Glass Works | 284, -195, 0, 0 | 284, -200, 1, 4.6 | 1 x 1 |
| 13367 | Gilded Suspension Bridge | 282, -195, 0, 0 | 282, -200, 1, 4.6 | 1 x 1 |
| 13368 | Candescence Hall | 281, -195, 0, 0 | 281, -200, 1, 4.6 | 1 x 1 |
| 13369 | Metal Works | 280, -195, 0, 0 | 280, -200, 1, 4.6 | 1 x 1 |
| 13370 | Candescence Hall Steps | 281, -196, 0, 0 | 281, -201, 1, 4.6 | 1 x 1 |
| 13371 | Stately Concourse | 281, -194, 0, 0 | 281, -199, 1, 4.6 | 1 x 1 |
| 13372 | Along a Resplendent Corridor | 281, -193, 0, 0 | 281, -198, 1, 4.6 | 1 x 1 |
| 13373 | Regal Repository | 280, -193, 0, 0 | 280, -198, 1, 4.6 | 1 x 1 |
| 13374 | Cylindrical Stairwell | 281, -192, 0, 0 | 281, -197, 1, 4.6 | 1 x 1 |
| 13386 | Fluvial Aqueduct | 282, -201, 0, 0 | 282, -201, 0, 4 | 1 x 1 |
| 13381 | Fluvial Aqueduct | 281.75, -202, 0, 0 | 281.75, -202, 0, 4 | 0.5 x 1 |
| 13382 |  | 282, -200, 0, 0 | 282, -200, 0, 4 | 1 x 1 |
| 13383 |  | 282, -199, 0, 0 | 282, -199, 0, 4 | 1 x 1 |

## Acceptance

- The four ways between the banks 13370, 13364 and the water 13386 meet; the other 387 routes of the city and the House are as before.
- No room overlaps another; no room but the 20 above changes its place or floor.
- The rock is open under both bridges and closed over the grotto; no look into nothing from the water, the banks or the grotto.
- From 13361, 13364, 13367 and 13370 the water is drawn, and from the water those four; the grotto and unknown rooms are not (Discovery).
- Seen once in the baked game, also from 13360 and 13368, where the water is not drawn by ADR 0610 section 4.

## Validation

Capture rooms: 13364, 13370, 13361, 13367, 13386

Fast: tests.test_specs_apply. Deep: place_by_hand.py check on the applied spec, the routes and overlaps in memory, the rock's looks in memory.
Then a look in the game after the bake.

## Decisions and evidence

`<storage>/topics/edhil-1230/c2-review.md` (table, routes, rock, sight, tied rows), section.md, checks.csv, c1.md.
No hand row is tied to the old cells. found.json is out of date once the spec is applied; the coordinator refreshes it.

## Handoff / resume

Updated: 2026-12-30
Implemented: the spec tools/place_by_hand/ost_in_edhil_workshops.json on mapedit/edhil-workshops, not applied
Next action: two looks at the spec, then place_by_hand.py dry-run, apply, check
Blockers / unverified: nothing seen in the game yet

## Decisions and evidence

2026-12-30: acceptance 3 is not strictly met: FIX.2408's strip shows under the water at the bank openings of 13386 (<storage>/topics/edhil-1230/c2-rays.md). Open: FIX.2408 in the same package, or the strip named as known. The placement itself does not change.

## Decisions and evidence

2026-12-30 later: the note before this one is wrong in part. The escaping look starts inside the rock, so no player has it. Left for a player: a sliver between the jamb and the wall's cut end from a bank's edge (FIX.2408's branch closes it), and the rock's top ending short of built rooms seen from the raised camera (old, general, own ticket). See the correction on c2-rays.md.

## Decisions and evidence

2026-12-30: applied on mapedit/edhil-workshops @ cde66aebee. Dry run and apply ok; check names one pair, 13374 up 13357, a portal between two spaces that did not meet before either. 84 new values, 20 rooms, nothing changed or removed. Evidence: <storage>/topics/edhil-1230/c2-probe/RESULT.md. Open: gate, found.json, bake, the look.

## Independent review 2026-12-30 · 5a45d561bf11 · edhil_c2_review

- reviewer: edhil_c2_review
- model: Codex GPT-6.3 high
- day: 2026-12-30
- sha: 5a45d561bf11
- verdict: land
- check: test_specs_apply.py, test_hand_exits_meet.py, test_cave_shell_corners.py, open_rock_sights_smoke
- source: storage/topics/edhil-1230/c2-independent.md and storage/jobs/joined-gate-edhil.log
- recorded_by: 01a2c13c-3375-7841-aaf7-c541898cc20f

## Cave banks in package bake1231, 2026-12-31

The package made the workshops' rooms cave rooms (FIX.2246), and both banks of the water were shut by rock. Fixed on fix/1813-cave-banks-1231 @ 3a546c042b, merged by the coordinator into integration/bake-1231 (0c5292ed53): a level way between cave rooms of two storeys opens where one of them is open water. Opening at the banks 2.7 to 5.5 and 5.2 units; looks from bank to water 0 to 49 and 56 per cent, water to bank at eye height 0 to 84 and 79. No hand layer. The user's decision of 2026-12-31, as Codex passed it on over the board (8184ded13bd0), on stopping the two duplicate gate runs: "Yes, stop both duplicate runs". Both are stopped; the package's gate runs the smokes of 3a546c042b. Open: the package's landing, then the visual checks.
