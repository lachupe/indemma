---
id: "BAKE.230"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "af654083-97a6-5dbc-ba28-41be259894a9"
verification: {"measurement": "Seconds and box sizes on the real map, equal heights if changed"}
topic_plan: "self"
fast_check: "tests/test_banks.py"
deep_check: "Replay of the real map's banks and docks"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-230-1227@2161abc464"
worktree: "mume3d-bake-230"
stage_note: "Ready for the coordinator, for a bake AFTER the second one of 27 Dec; needs a bake. Sits on perf/bake-164-1227. Bank heights are worked out only round the docks, near_water() only near water and once. Output of the decks stage and of the water sheet equal before and after; about 1 s less. Reviewed by the Bake session (diff read, test_banks and lint run); landing gate PASSED on this SHA."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "af654083-97a6-5dbc-ba28-41be259894a9", "machine": "archalpha", "worktree": "mume3d-bake-230", "branch": "perf/bake-230-1227@2161abc464", "started": "2026-12-27T05:26:54Z"}
---

# BAKE.230 — Step 5 may work out docks' banks and the land near water over a box as wide as the map
## Goal and scope

Request: "raw performance of the baking" and "send more tasks to antigravity" (the user, 2026-12-26).
Found by reading, not measured: `bake/water/dock_root.py` `bank_heights()` and `bake/water/banks.py` `near_water()` may do
what BAKE.164 cured in `banks.py` for the bank rule: work on one box round all their points, although the points stand in
a few places far apart.
Measure first on the real map: seconds of each, the box's size and the share of it that is needed. If both together cost
under 1 s, write the numbers here and close the ticket without a change. Else cut the box into runs as BAKE.164 does, with
its helpers and not a second copy, same bytes.
Depends on: BAKE.164 (perf/bake-164-1227 @ 1e405a85b0, handed over).
Fact and owner: none new.

## Acceptance

- The measured seconds and box sizes stand here.
- If changed: byte equal heights on the real map and on made-up lands, and the seconds before and after, side by side.

## Validation

tests/test_banks.py and every other Python test that imports the changed files, directly or through others: the landing
gate does not run them all.

## Decisions and evidence

Replay scripts of BAKE.164: storage/bake-review-1221/bake-164/.

## Handoff / resume

Updated: 2026-12-27
Next action: measure
Blockers / unverified: whether it costs anything

## Note 2026-12-27

Delivered perf/bake-230-1227 @ 4098e479fb (off origin/perf/bake-164-1227 @ 1e405a85b0). Measured first on real 4976x10576 map (storage/bake-review-1221/measure_bake_230.txt): 52,626,176 pts, 97,937 wet (0.19%), 9 docks; dock_root.bank_heights() ran V.sheet_bands + banks.wanted across 5 full-width bands (14,066,080 pts) for 9 docks needing 2,268 pts (0.016%, 1.63-2.01s CPU); banks.near_water(wet) took 0.19-0.29s CPU per call and ran twice in stand_hold (~0.50s total; near=223,337, 0.42%). Combined ~2.2s (>1s threshold). Changes: added _sheet_box() in bake/water/dock_root.py evaluating only intersecting V._tiles() for each dock's padded box and running banks.wanted() on that box; rewrote banks.near_water() using BAKE.164's column_runs() on rows then columns and passed optional near= into core_hold() so stand_hold() computes near_water(wet) once; added parity unit tests in tests/test_banks.py. Real-map side-by-side (measure_bake_230_sbs.txt, 3 alternating pairs old vs new): bank_heights CPU 1.388->0.214s, 1.267->0.257s, 1.202->0.266s (median 1.267->0.257s, -79.7%), all 9 dock+reach boxes SHA e2c5575a9e72 identical; near_water CPU 0.269->0.011s, 0.249->0.041s, 0.245->0.056s (median 0.249->0.041s, -83.5%), all 52.6M pts SHA 3ebee2e616f4 identical. Full decks_stage parity (measure_bake_230_decks.txt): fine SHA b1bbdfe9f877d1a0, final SHA 0ae57132720e3b5a, len(out)=5 byte-for-byte identical, wall 5.4->4.3s / CPU 4.9->4.1s. Tests: all 44 water/planes Python test modules passed on arch (nice -n 19); ruff_check clean; rented landing gate on vast-9950x PASSED in 23s (35/35 Python, gate record on arch).

## Note 2026-12-27

Follow-up (perf/bake-230-1227 @ 2161abc464): extracted water_verdict.tile_sheet(lab, model, sheets=None) and called it from both sheet_bands() and dock_root._sheet_box(). Verified: ruff clean (0 new); all 16 water_verdict/test_banks Python modules passed on arch; sheet_bands parity (d2ee2b0bb4efc7fa b130a6f28d002984 == old) and decks_stage parity (b1bbdfe9f877d1a0 0ae57132720e3b5a 5, wall 4.3s / CPU 4.1s) byte-for-byte identical; rented landing gate on vast-9950x PASSED in 26s (35/35 Python, gate record on arch).
