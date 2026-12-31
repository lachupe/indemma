---
id: "FIX.737"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2f8ab671d38d", "verdict": "land", "check": ["test_count_bands.py"], "source": "<storage>/topics/bugfixing-1230/review-359.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.737 — Review every verify warning and counting limit (data/count_bands.json): which still mean a defect, which are stale, and lower or close each
## Goal and scope

The user, 2026-11-30 evening, when raising seat_under from 15 to 16 for package s1130j: "add a ticket to look at all warnings
and such limits". The release verify (bake/verify.py) and the package's checks carry 62 counting rows in
data/count_bands.json (base, warn, fail, why) and the rule rows; many print warn lines on every bake that nobody reads, and
several ceilings were set from one bake and only ever moved by hand.

Owned paths: data/count_bands.json, bake/count_bands.py, bake/verify.py (only the lines that report), docs for the bands.

## Acceptance

- One table (in this ticket or a doc it links) with every counting row: today's count on main's bake, its band, whether it
  is a real defect census, a report only, or stale (its census code changed, its defect class is gone).
- For each row a proposal: lower the base to today's count, turn warn into fail, drop it, or keep it with a reason. The
  user decides every widening and every drop (bands widen only by the user's word).
- Warn lines that stay say what to do about them, or move to a report that is not printed on every package.
- Rows whose census code changed with a branch (as seat_under with b11's cad6b7a45) get a rule: the branch that changes a
  census states the new count in its hand-over, so a package does not fail on a truer count.

## Validation

Read only plus a dry run of bake/verify.py on main's data/world; text and band changes go through quick_gate.

Named checks: tests/test_count_bands.py asserts that every row of data/count_bands.json has its base, warn, fail and why, and none is stale against its census.

## Decisions and evidence

- 2026-11-30: seat_under 15 -> 16 by the user (s1130j, b11's truer seat census counts 98938 S rock arch).

## Handoff / resume

Updated: 2026-11-30 Europe
Commit: none
Implemented: nothing
Validation: none
Next action: measure every counting row on main's bake and fill the table
Blockers / unverified: none

## State 2026-12-17 (old bugs batch 13): still open; first slice, the verify rows measured

Still open: no row of data/count_bands.json was reviewed since 2026-11-30 (git log on the file: only FIX.798's deck_ends row).
77 counting rows and 44 rule rows today. Measured from the release verify of the latest finished bake (bake log
20261217-110545-world, step10.log, main just before c52e8a20d8), plus the package's found step (bake1217v):

| row | today | base (basis) | band | proposal |
|---|---|---|---|---|
| ground_walk_peaks | 0 | 1 (limit) | warn 0, fail 2 | lower base to 0 |
| ground_stand | 7 | 5 (limit) | warn 0, fail 2 | warns every bake and sits AT its fail edge (8 fails): a real defect census; find the 7 rooms (bake/tools/ground_census.py stand_intrusions) before anything else |
| ground_seams | 6 | 6 | warn 0, fail 2 | keep |
| deck_ends | 9 | 9 | 0 / 0 | keep (FIX.798) |
| seat_sill | 1 | 6 | 0 / 0 | lower base to 1 |
| seat_size | 1 | 1 | 0 / 0 | keep |
| seat_reuse | 4 | 5 | 0 / 0 | lower to 4 |
| seat_under | 7 | 11 | 0 / 0 | lower to 7 |
| seat_door, seat_unseated, wayin_unrecorded, land_touched_alone, land_nb_off, land_crest_at, house_core, house_no_model, house_double | 0 | 0 | 0 / 0 | keep (zero rules in counting form: candidates to move to `rule`) |
| water_reaches | 3788 | 3297 (landed, least) | 10%, fail 2497 | raise base to 3788 (a tightening for a `least` row) |
| water_dry_beside | 18 | 60 | report only | lower to 18 |
| pits_said | 34 | 35 (landed) | 30%, report only | lower to 34 |
| faces_half | 200 | 192 (landed) | 25%, report only | over its base: report only, never acted on; user: drop or turn into a fail band |
| faces_whole_open | 9 | 8 (landed) | 50%, report only | same |
| mouth_unlaid_walk | 21 | 10 | report only | warns every bake: list the 21 mouths (E14/E20) or drop |
| mouth_unlaid_tear | 17 | 15 | report only | warns every bake |
| mouth_unlaid_dip / _falls / _bridge | 1 / 1 / 1 | 0 | report only | warn every bake: 8466:north, 16444:west, 7349:south; each a case to fix or a hand exception |
| mouth_unlaid_flat | 31 | 0 | report only | warns every bake (31 mouths raised alone on flat land): stale base or a real defect class; needs a reading |
| mouth_unlaid_water | 6 | 6 | report only | keep |
| mouth_unlaid_mouth | 0 | 1 | report only | lower to 0 |
| mouth_unlaid_stand, _under, _moves | 0 | 0 | report only | keep |
| mouth_tilted | 21 | 26 | report only | lower to 21 |
| mouths_hand | 0 | 0 | report only | keep |
| found_flags | 0 | 0 | fail 5 | keep |
| registry_kinds | 1 | 0 | fail 15 | warns every package ("reading kinds with no row in data/props/registry.json: 1"): add the row |

Not measured in this slice (no bake step prints them; each needs its census tool run on the world): miniature_* (6 rows,
tools/place_walls_census.py), floating_piece_edges and stand_in_mass_off_floor and side_closers_closed_no_closer
(tools/side_closers_census.py), cave_shell_* (11 rows, cave_shell_census.py), vertical_ways_* (3, bake/tools/vertical_ways_census.py),
materials_* (4; materials_floor_not_drawn measured today: 160 against 150, see FIX.747), two_surfaces_* (13).

Next action: the user decides the widenings and drops; the lowering rows above are tightenings a branch may make, judged
by bake/tools/band_dry_run.py before a package (a row with fail 0 lowered to today's count fails the next package on any rise,
so lower them in the branch of a bake that confirms the count). Then measure the census rows.

## Note 2026-12-31

31 Dec: the table is written (77 counting rows with today's count, band, kind and one proposal each): storage/topics/bugfixing-1230/w11-limits.md. Proposals: lower 13, drop 16, keep 48, no widening. The 16 drops need the user's word. Counts of 41 rows not found: 40 belong to censuses that no bake runs.

## Note 2026-12-31

31 Dec: the user, asked whether the 16 limits that guard nothing may be deleted (13 two_surfaces rows never given a number, 3 vertical_ways rows replaced by tests/way_plate_ratchet.json), answered: "yes". They go out with their checks on the next-bake branch fix/land-bake-b-1231; no bake is run for it.

## Independent review 2026-12-31 · 2f8ab671d38d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2f8ab671d38d
- verdict: land
- check: test_count_bands.py
- source: <storage>/topics/bugfixing-1230/review-359.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
