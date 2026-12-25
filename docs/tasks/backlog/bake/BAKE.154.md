---
id: "BAKE.154"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "files a height window names in its kept piece, before and after, on the rehearsal map; and windows read back in step 5 of the next normal bake"}
topic_plan: "self"
fast_check: "tests/test_story_cache.py"
deep_check: "rehearsal bake, comparison of the files opened with the files named, next normal bake"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "48d143155770 2026-12-23"
landed_work: "48d143155770"
review: {"reviewer": "Fresh reviewer of the kept heights", "day": "2026-12-22", "sha": "48d1431557", "verdict": "land", "check": ["test_bake_replay_keeps.py", "test_solve_regions.py", "test_story_cache.py", "test_bake_rules_page.py"], "measured": "made-up map: a window names 298 entries before, 187 after; one byte more in murals.json: all windows solved again before, all read back after", "remaining": "windows read back in step 5 of a normal bake; exact words of rule 4.9; Arda cache recorded by making(); a shift entry without its reads file", "source": "<storage>/bake-review-1221/checks/review/REVIEW-154b.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "48d143155770 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.154 — Every kept height hangs on 1,087 files it does not use: the story cache sums all inputs of the bake to keep the sums of its arguments
## Goal and scope

Request: the user, 2026-12-21: "So, can the step take a change detection protected (cheaply) input, only recalculate what is required." and "Change detection - does it work?"
Found by the Bake session on 2026-12-22 while it prepared BAKE.153 (the land step becomes four steps).

Before its two trial passes the land step asks the story cache for the sums of the files it was handed. `bake/shared/story_cache.py`, `input_sums()`,
called `bake_inputs.input_sums()` without naming files: that one opens and sums ALL inputs of the bake (76 entries, among them the whole folder
`data/world/readings/`), and the caller then threw away every sum but those of its arguments. `bake_inputs.input_sums()` reads for its caller
(`code_ran.for_caller`), so every file it opens counts as read by the land step. The height windows take over everything their process read before
them (`bake/land/reads_before_windows.py`), and the kept trial shifts and the stamp name the reads of the whole process.

Measured on the store of the last landing (2026-12-21, read only): each of the 11 height windows names 1,311 reads, 1,087 of them files of that list. So one
byte in any mural, reading, prop or word list threw away every height of all three passes. The kept trial shifts name 1,223 paths, 875 of them from the list.

Effect in the bakes: in 25 of the last 37 runs of step 5 all 11 windows were solved again in every pass, 105 to 190 s with what hangs on them, and never
only some of them. The four runs whose logs still exist show two causes: at 15:07 and 16:53 on 2026-12-21 files that were read had moved (this ticket), at 13:12 and
18:43 a file of the socket code had moved (`socket_bed.py`, `socket_fit.py`; BAKE.153).

Outcome: the story cache sums the files the bake was handed and opens no other. A window names what it and the stages before it really read.

**What the first review found (07:55): the sum of everything had hidden three gaps.** With the one line changed alone, a changed file of these kinds would have left old heights in the bake, and nothing would have said so:
- *A.* a file read while a module is imported, before the process begins to record: `data/vocab/terrain_kinds.json`, read by `bake/shared/common.py`;
- *B.* a file that a memo hands over, named by its size only: `readings_sides.json` and `landmarks_hand.json`, through the memo of the hand layers;
- *C.* the files of another kept result that is read back inside the making: only its code was handed on (found by the Bake session while repairing A and B).
They stood in five places that each recorded a making by hand: the height windows, the fine stamp, the surface state, the story shifts and the verdicts of the land's checks.
So the ticket also makes one way to record a making, `making()` in `bake/shared/surface_resume.py`: the code record of the making knows the files of A, B and C with the sum each had at the reading
(`code_ran.Run.handed_data()`), and the recording takes them in (`reads.Recording.hold()`). A result that is read back hands its files on (`reads.hand_on()`). Rule 4.9 of `docs/contracts/bake-rules.md` states it.
Limits, said beforehand: an edit of `gems_hand.json` still wakes all windows, because the land step really reads that file whole; that and the socket code go with BAKE.153.
No value the bake makes changes.

Depends on: none. Constraints: ADR 0458 (a step takes what it reads), ADR 0291 (a window's key holds exactly the values its solve takes), rule 3.2 of `docs/contracts/bake-rules.md`.

Fact and owner: none new (`bake.height_window_key`, owner `bake/land/solve_regions.py`, stays as it is).

## Acceptance

- The key of the story cache opens only the files the bake was handed.
- A height window and the kept trial shifts name no file of the list that no code of the land step opened itself.
- Nothing is lost that the sum of everything hid until now: every file the land step opens is named by its record or stands in the machinery (compared once with what the process really opened).
- Every kept result names each file its making used, also one read at an import, one from a memo and those of a kept result inside it; each of the three has a test that is red on the old code.
- There is one way to record a making; a test finds a second one.

## Validation

Named checks: `test_story_cache.py` (`test_the_key_opens_only_the_files_the_bake_was_handed`, red with the old line), `test_bake_replay_keeps.py` (`KeyHoldsEveryInput`), `test_solve_regions.py` (`ReadsKeepTheWindows`),
`test_bake_rules_page.py` (`KeptResults`).
Measured on the rehearsal bake's map: how many files a window names before and after, and the list of files opened but not named.
Rides in a normal bake (ADR 0524); its step 5 log says how many windows were read back.

## Decisions and evidence

- 2026-12-22, Bake session: the smallest change that removes the cause. `bake_inputs.input_sums()` already takes `names`; an empty list leaves the arguments. The sum of
  everything stays where it is meant: in the manifest and in the developer's snapshots.
- 2026-12-22, Bake session, after the first review (`<storage>/bake-review-1221/checks/review/REVIEW-154.md`): the general repair, not the three files by hand. `reads.start_process()` does not take in what was read at imports,
  because the record of the making holds it already for every module that ran in it.
- The first bake with it solves all height windows and runs both trial passes once more, because their records name more files than the kept ones.
- Measured on the rehearsal's map, 2026-12-22 (`<storage>/bake-review-1221/checks/opens/names-compare.txt`): a height window names 298 entries before and 187 after. 112 left it (murals, props, light readings), one came (`found_facts.json`). The files of A and B stand in every window with their sums.
- Measured by one byte more in one file (`<storage>/bake-review-1221/checks/opens/oneedit/`): `data/props/murals.json` made all windows of all three passes again before; now both windows, the stamp, the surface and the shifts are read back and only `manifest.json` differs.
  `terrain_kinds.json`, `readings_sides.json` and `landmarks_hand.json` still make all windows again, as they must.
- What it spares by main's history: of the 683 commits since 8 December that touch `data/`, 96 changed a file that a window named before, 27 one that it names now (11 of them the gems). The rest goes with BAKE.156 and BAKE.153.
- Older tickets on the same symptom: FIX.982 (a fork made the cache keep nothing), FIX.995 (hand readings read whole), BAKE.109 (a bake with unchanged inputs).

## Handoff / resume

Updated: 2026-12-22 09:20 (Europe/Berlin)
Commit: 48d1431557 on perf/bake-154-handed-sums-1222 (on the state of the 13:00 bake)
Implemented: the one line in `bake/shared/story_cache.py`; one way to record a making, rule 4.9, the tests
Validation: the tests of the touched modules green (21 modules, one at a time); the rehearsal bake passed; the names and the one-byte runs above
Next action: a second look by a fresh reviewer; the 22:00 bake
Blockers / unverified: how many bakes it spares by itself is not measured yet

## Independent review 2026-12-22 · 48d1431557 · Fresh reviewer of the kept heights

- reviewer: Fresh reviewer of the kept heights
- day: 2026-12-22
- sha: 48d1431557
- verdict: land
- check: test_bake_replay_keeps.py, test_solve_regions.py, test_story_cache.py, test_bake_rules_page.py
- measured: made-up map: a window names 298 entries before, 187 after; one byte more in murals.json: all windows solved again before, all read back after
- remaining: windows read back in step 5 of a normal bake; exact words of rule 4.9; Arda cache recorded by making(); a shift entry without its reads file
- source: <storage>/bake-review-1221/checks/review/REVIEW-154b.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
