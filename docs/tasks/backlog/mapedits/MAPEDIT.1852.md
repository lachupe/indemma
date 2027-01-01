---
id: "MAPEDIT.1852"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Dol Guldur cave layout"
verification: {"visual": "Aligned shaft, pit and landings with no false returns"}
topic_plan: "self"
fast_check: "Compare all 277 cells and 61 descents. Check hand spec and geometry."
deep_check: "Inspect shafts, drops and crossings after scheduled bake"
stage: "in-progress"
branch: "mapedit/dg-crossings"
worktree: "mume3d-dg-crossings"
assignment: {"session": "01a2ce88-026c-76c0-8ccc-9c0b571664bd", "name": "Dol Guldur cave layout", "machine": "archalpha", "worktree": "mume3d-dg-crossings", "branch": "mapedit/dg-crossings", "started": "2026-12-31T23:56:11Z"}
implementers: ["01a2ce88-026c-76c0-8ccc-9c0b571664bd", "Dol Guldur cave layout"]
review: {"reviewer": "Dol Guldur independent crossing reviewer", "model": "Codex", "day": "2027-01-01", "sha": "4da570394945", "verdict": "land", "check": ["test_review_crossings.py", "test_hand_exits_meet.py", "test_place_by_hand.py"], "remaining": "First 17 placements only. Six offsets and two additional skipped storeys need inspection. Check the pit, sinkhole, stair and one-way drops in game after the next shared bake.", "source": "storage/readings/dg-layout/review.md and review-generated.log", "topic": {}, "recorded_by": "01a2cdfb-eb5a-7ec1-8c90-e88590316e74"}
---

# MAPEDIT.1852 — Dol Guldur cave layout — bring displaced vertical routes together while keeping crossings separate

## Request

> Have you studies the layout? How can we do it? How can we handle complicated crossings? Whats the best way to handle all up/down connections?
>
> Start implementing the layout

Rooms and outcome: first pass on the Dol Guldur cave interior. Bring the displaced pit, shaft, pond slide, bend and stair landings into their columns. Keep the existing graph, storeys, secret faces and one-way drops. The 277-room design study in knowledge proposals/dol-guldur-2026-12-31 is the baseline. This starts the layout and leaves residual offset routes for separate review.

## Acceptance

- Place the 17 cells below in space:dol-guldur, using local centre coordinates. Preserve all horizontal vectors, previous vertical alignments and unrelated rooms. No duplicate occupancy.
- Of 61 internal descents, increase overlapping footprints from 48 to 55 (exact centres from 46 to 53). Two of those 55 skip an index. The offset 115930 to 115929 also skips an index. Do not cut through intermediate rock by hand. Keep 115714 south of the occupied cave-in cell at 115739. No false return from 116021 or 115797.
- Check every end and the room above and below each new crossing, including the pond balcony. No change to camp, sizing rules, world inputs beyond these hand rows or generated outputs.

## Edit and acceptance

Fact and owner: room.hand_position via tools/place_by_hand.py for new local rows. No world hand positions move. Undo by reverting only these new rows and their spec. The table gives the prior positions from the baseline.

```
Room   before X Y level -> after X Y level
115685 507 -189 2 -> 507 -187 2
115714 503 -184 -1 -> 503 -182 -1
115728 507 -187 2 -> 507 -185 2
115729 507 -188 2 -> 507 -186 2
115791 497 -183 6 -> 497 -182 6
115792 497 -184 6 -> 497 -183 6
115793 496 -184 6 -> 496 -183 6
115794 495 -184 6 -> 495 -183 6
115795 495 -185 7 -> 495 -183 7
115796 495 -186 7 -> 495 -184 7
115824 497 -193 0 -> 498 -188 0
115825 498 -193 0 -> 499 -188 0
115826 499 -193 0 -> 500 -188 0
115827 500 -193 0 -> 501 -188 0
115860 499 -193 1 -> 500 -188 1
115864 502 -193 0 -> 503 -188 0
115929 513 -188 -1 -> 504 -187 -1
```

## Validation

Check the spec, before/after geometry and landing gate. After the next planned package check the two-way shaft, the sinkhole side opening, sealed crossings, one-way drops and stair in the game. Refresh found only in the landing checkout. No worker bake.
Capture rooms: 115795 115827 115714 115929

## Independent review 2027-01-01 · 4da570394945 · Dol Guldur independent crossing reviewer

- reviewer: Dol Guldur independent crossing reviewer
- model: Codex
- day: 2027-01-01
- sha: 4da570394945
- verdict: land
- check: test_review_crossings.py, test_hand_exits_meet.py, test_place_by_hand.py
- remaining: First 17 placements only. Six offsets and two additional skipped storeys need inspection. Check the pit, sinkhole, stair and one-way drops in game after the next shared bake.
- source: storage/readings/dg-layout/review.md and review-generated.log
- recorded_by: 01a2cdfb-eb5a-7ec1-8c90-e88590316e74

## First placement pass and verification

Pushed mapedit/dg-crossings at 4da5703949. The source layout probe (storage/readings/dg-layout/probe.json, job dg1852-roomcheck) gives exactly 17 moved centres of 277, all 607 destinations preserved, no clashes, lost, stale or dead lines. Seven moved-room end warnings in check.log are inherited, all seven got closer. Across the frame 53/61 descents satisfy the stack rule, up from 48. Six offsets and two other skipped levels remain. 77 tests passed. The full room fingerprint with the extra fixture timed out at baseline. Reused the other proofs and checked all 277 using --rooms, 0 differences against the previously baked world, unchanged arrows and entrances. Only the source probe reflects this edit before refresh. Independent review in storage/readings/dg-layout/review.md. Interactive comparison in knowledge proposals/dol-guldur-2026-12-31/crossings.html. Job dg1852-gate is queued. After the gate check handover, then coordinate a found refresh and the next planned landing bake. Visual acceptance remains open.
