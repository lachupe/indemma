---
id: "BAKE.166"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.166"]
owner: "unassigned"
verification: {"measurement": "The blades: line of a cold step 5 is under 60 s where it was 299 to 341 s on 2026-12-21, and the land files are the same"}
topic_plan: "self"
fast_check: "test_land_mask: no needle or pit made, held points and bounds kept, only the changed points and those beside them looked at"
deep_check: "Step 5 of the next bake that computes its blade bands: the same land files, the blades: line in seconds"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake", "mume-18"]
landed: "8a419f706a85 2026-12-22"
landed_work: "8a419f706a85"
review: {"reviewer": "a fresh review agent (REVIEW-165-166, REVIEW-1401)", "day": "2026-12-22", "sha": "8a419f706a", "verdict": "land", "check": ["test_land_mask.py"], "measured": "one blade band of the land: 64.5 s before, 2.4 s after, the same land byte for byte", "remaining": "the seconds of the blade pass in the next cold land bake (299 to 341 s before)", "source": "<storage>/bake-review-1221/checks/review/REVIEW-165-166.md, and REVIEW-1401.md for the last commit", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "8a419f706a85 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.166 — Land written through a mask scans the whole band for a handful of points: 5 minutes of every land bake
## Goal and scope

Request: the user, 2026-12-21, on the bake review (`<storage>/bake-review-1221/REVIEW.md`, bug B): "Yes, please, fix two bugs."
Outcome: `land_mask.write()` costs what it changes. It built whole-window float64 arrays and ran the needle test twice over the whole window for every
write, also for an empty mask. The blade pass writes 11 times a band of 512 x 10576 points, 10 bands, mostly with nearly empty masks.
The settling now looks at the points the write changed and those beside them; nothing changed, nothing looked at. `needles.py` stays the one owner of
the needle rule: `spikes()` over a grid and `spikes_at()` at single points share one comparison.

Scope: `bake/shared/land_mask.py`, `bake/shared/needles.py`, `tests/test_land_mask.py`. Not in scope: the passes that call it.
Depends on: none. Related: BAKE.118 (proposal B1 of its study), BAKE.123 (the needles).
Constraints: the same bytes for every land; ADR 0140 (workers do not bake).

Fact and owner: a needle of land, `bake/shared/needles.py` (unchanged).

## Acceptance

- Every write gives the same land and the same counts as before, byte for byte.
- A write that changes nothing never runs the needle test; one that changes n points asks about 9 n points at most.
- The blade pass of a cold land bake takes seconds, not minutes (it took 299 to 341 s on 2026-12-21).

## Validation

`test_land_mask`. Deeper: the `blades:` line of step 5's log in the next bake that computes its bands, against 299 to 341 s.

## Decisions and evidence

Measured 2026-12-21 on the test machine without a bake.

- 70,000 random cases against the old module in two runs, 101,436 more by the reviewer with cases of its own. The first 30,000 (windows at the grid's edge, held points, bounds, NaN and infinite heights, float16/32/64, masks from empty
  to full): equal bytes and equal counts in all. 20,474 changed land, 12,400 settled points, 4,629 gave way, 4,663 left held ones.
- One real band (rows 2560 to 3072 of the released land) through `_blade_band()`: 64.5 s before, 2.4 s after, of which the 11 writes 61.2 s and 0.41 s;
  same bytes. The same with 1 % of its points raised by 6: 50.5 s and 3.7 s; same bytes.
- A rough write over a quarter of the band (349,582 points settled): 6.3 s and 1.1 s; same bytes.
- Step 5's own clocks on 2026-12-21: `blades: 735 points ... in` 341.0, 305.8 and 299.4 s (three bakes that computed the bands), 7.4 s where they were read back.

- The land's joins write the same way (`checks/borders_write.py`, the real land, same counts): the whole pass 77.7 s before, 2.4 s after.

The review (2026-12-22, a fresh reviewer, `<storage>/bake-review-1221/checks/review/REVIEW-165-166.md`): land it. No difference in any input a caller can give.
It found that no test noticed a wrong offset of a bound or a missing ceiling; the code was right, and commit 8a419f706a adds the test.

The module is in the code key of the land steps, so steps 5 and 7 run once more: it belongs in a package that bakes the land anyway. In a package without
another change of the land the land files must come out equal byte for byte.

## Independent review 2026-12-22 · 8a419f706a · a fresh review agent (REVIEW-165-166, REVIEW-1401)

- reviewer: a fresh review agent (REVIEW-165-166, REVIEW-1401)
- day: 2026-12-22
- sha: 8a419f706a
- verdict: land
- check: test_land_mask.py
- measured: one blade band of the land: 64.5 s before, 2.4 s after, the same land byte for byte
- remaining: the seconds of the blade pass in the next cold land bake (299 to 341 s before)
- source: <storage>/bake-review-1221/checks/review/REVIEW-165-166.md, and REVIEW-1401.md for the last commit
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
