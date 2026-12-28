---
id: "BAKE.152"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "a full run of 3r is shorter with equal bytes"}
topic_plan: "self"
fast_check: "tests/test_room_facts.py"
deep_check: "old and new rows and rooms.var, equal at 1 and 4 workers"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "c80797128db1 2026-12-27"
landed_work: "c80797128db1"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.152 — The room step (3r) packs every row a second time on one core
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Is the calculation efficient? Is it workin in parallel? May it be simplified, trimmed down?"
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: step 3r, which decides what each room looks like and holds, gives finished rows out of its workers. Today `update_rows()` (`bake/rooms/transform_rooms.py:165-176`) reads the JSON of every room back, parses it, writes the same JSON again,
drops the defaults, walks each value in Python and deflates it, on one core, at every change of code: 11 to 14 of 38 seconds.
The workers return the packed bytes; the parent only compares and puts. `update_rows()` goes.

Constraints: rules 3.4 and 3.5 of `docs/contracts/bake-rules.md`. Only 3r and 9 have the file in their key.

Fact and owner: none changes.

## Acceptance

- `rooms.var` and every row keep their bytes with one worker and with four.
- The seconds of a full run of 3r, before and after, stand here.

## Validation

Fast: `tests/test_room_facts.py`. Deeper: the rehearsal bake, the next normal bake.

## Decisions and evidence

- `<storage>/bake-review-1221/steps/3r.md`, sections 7, 8 and 13 (the seconds are estimates from the bake's log and one trial).

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker; about 50 lines in two files
Blockers / unverified: none

## Note 2026-12-27

Taken next, on Performance's advice of 2026-12-27: the surest gain on a full run, 11 to 14 of 38 s of 3r by the old estimate.

## Note 2026-12-27

perf/bake-152-1227 @ b2e15e5342: workers of 3r encode room_encoded rows directly via store.Encoded, update_rows() removed, produced/old freed before export. Whole-map 30057-room parity 1w/4w full+inc byte-for-byte identical, code_ran 59 recorded / 11 dynamic identical, 4w full 3r median 50.90s -> 38.67s (-12.23s, -24.0%), parent peak RSS 2616.7MB -> 2321.7MB (-295.0MB). Rented landing gate PASSED in 43s (34/34).

## Note 2026-12-27

perf/bake-152-1227 @ b3c05c220c: merged origin/perf/bake-205-1225 (3f25f8e5ec) and dropped duplicate store.Encoded (grep count=1, trial merge with origin/bake/nb2-check-1226 clean with count=1), kept produced/old release before export. Whole-map 30057-room 1w/4w full+inc parity vs 7f21d64c93+3f25f8e5ec byte-for-byte identical; 4w calm pair 43.71s -> 37.95s (-5.76s, -13.2%), parent RSS 2505.9MB -> 2206.9MB (-299.0MB). Rented landing gate PASSED in 42s (41/41).

## Note 2026-12-27

Review fixes on perf/bake-152-1227 @ c80797128d: - Added upgrade orphan-sweep test (test_upgrading_a_store_without_row_made_lines_drops_removed_room_rows): verified RED without the sweep in export() (mume:110 kept), GREEN with it. - Dropped hasattr(update_rows) assertion, merged duplicate worker-count test, dropped needless record copy/pop in build/encode_room. - All measured pairs with loads (30,057 rooms): - Pre-205 3x alternating 4w full 3r (measure_bake_152.txt): pair 1 old 60.64s (load 10.87) -> new 47.80s (load 10.05); pair 2 old 48.11s (load 8.07) -> new 38.67s (load 5.79); pair 3 old 50.90s (load 5.56) -> new 37.03s (load 5.10); median 50.90s -> 38.67s, parent RSS 2616.7 -> 2321.7 MB. - Post-205 vs 7f21d64c93+3f25f8e5ec (measure_bake_152_post205.txt): 1w full 64.01s (load 3.36) -> 60.25s (load 3.36), RSS 2512.7 -> 2362.8 MB; 4w calm pair 43.71s (load 3.45) -> 37.95s (load 3.83), RSS 2505.9 -> 2206.9 MB; 4w noisy pair 65.70s (load 5.55) -> 68.89s (load 11.47), RSS 2503.8 -> 2217.4 MB; single inc(3/50 woken) 1w 12.16 -> 12.40s, 4w 11.96 -> 13.09s. - Incremental 3x alternating 4w pairs (50 woken, nice 19, measure_bake_152_inc.txt): pair 1 old 13.41s (load 8.35) -> new 15.00s (load 9.33); pair 2 old 41.52s (load 12.68) -> new 27.26s (load 20.66); pair 3 old 288.33s (load 19.84) -> new 13.38s (load 29.75); best 13.41s vs 13.38s (not slower; encoding 50 rows is ~15ms, ~13s is identical export). - code_ran: measure_bake_152.txt printed 'code_ran keys equal: False (old=str, new=str)' only because step.code is a hash string that changes when transform_rooms.py itself is edited; checking code_ran.Kept.of(tx, 'rooms', step['code']) confirmed all 59 recorded files and 11 dynamic tables are identical (0 added, 0 removed). - Touched tests: test_room_facts.Step + test_piece_store 24/24 OK; ruff clean (0 new).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
