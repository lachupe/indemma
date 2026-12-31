---
id: "BAKE.171"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "minutes of a resumed package's preflight, before and after"}
topic_plan: "self"
fast_check: "tests/test_preflight.py"
deep_check: "the next resumed package's steps.log"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "fixer agent aa6f1218"]
user_word: {"quote": "close", "day": "2026-12-31", "source": "chat, session Performance tickets; the question was: May I close BAKE.171 and leave the test recording off?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.171 — A merged repair runs the whole preflight again: parts whose inputs did not change are asked once more, 121 of the 300 minutes of the 13:00 package on 22 December
## Goal and scope

Request: the user, 2026-12-21: "My wish would be that it runs in 30 seconds. I know this is not possible, but right now landing some 10 tickets takes 4 hours." Filed by the Bake session on 2026-12-22.
Outcome: when a repair is merged into a stopped package, the preflight asks again only the parts whose inputs moved. Measured in bake1300 (<storage>/packages/bake1300/steps.log): five preflights, four of them whole, 33 to 35 minutes each. bake1300 merged its last repair (three files: step_folders.py, release.sh, one test) at 16:53 and asked 697 Python modules, the side probe, the rehearsal bake and 26 map edit files again. Today only the rehearsal bake knows a tree that passed. In scope: the parts of tools/preflight.sh (Python modules, map-bound files, map edit files, input guards, side probe) and the phases sync, specs, found, bands of tools/land_package.sh, which all start again when the merge brings a commit.
Depends on: BAKE.158, both halves, and one measured resume after it (decided by the Bake session, 2026-12-22 17:18).
Constraints: no third way to know that nothing moved: the fine key of `tools/test_cache.py` or the rehearsal's passed trees.

Fact and owner: none changes.

## Acceptance

- A part is left out only on a proof that nothing it read has moved, never by a list kept by hand.
- A red or cut-off part is always asked again.
- The log says for every part 'asked' or 'held from HH:MM'.
- A repair that touches no map edit file and no layout code asks for no layout.
- A changed test module or a file it read asks that module again. Tests with a made-up tree for each. BAKE.158 makes one map question of the many.
- This ticket leaves out the repeats.

## Validation

`tests/test_preflight.py`, with a made-up tree for each case of the acceptance. Deeper: the next resumed package, its steps.log.

## Decisions and evidence

- 2026-12-22 17:18, the Bake session: this ticket WAITS. First BAKE.158 lands, then one resume is measured, then it is decided whether this is worth building.
- Why, from steps.log of bake1300 (preflight of 15:41, 1971 s): the parts run side by side, so only the slowest counts. The 26 map edit files took about 1900 s, one after the other; Python 242 s, the side probe 195 s, the rehearsal 163 s.
  BAKE.158 makes the map edit files one question, about 80 s by estimate. A preflight then takes about 4.5 minutes instead of 33, and this ticket can save at most 4 minutes a resume.
- Holding the side probe or the rehearsal saves no time while Python is asked whole. Python and the side probe would have to be held together: to about 1.5 minutes by estimate; one alone gains about one minute.
- The proof is there already: `tools/test_cache.py` keeps a list, recorded with strace, of every file, folder and missing path a smoke touched, and trusts it only while nothing on it has moved. The Python modules would join it and `python-passes` would go.
- Never to be held: modules that read git, the network or the clock; those that watch processes (test_godot_slot, test_landing).
- The page with the table of parts and the risks: `<storage>/bake-review-1221/checks/bake171/PAGE.md`.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: after BAKE.158 has landed, read the seconds of the first resumed package
Blockers / unverified: the 80 seconds of BAKE.158 on the real map

## The user's words

2026-12-22, relayed by the coordinator (927ad807) about 18:20: 'WHAT DO YOU MEAN IN PREFLIGHT' and 'Restart from the same test'.

## Note 2026-12-23

2026-12-23, the user: 'I think an important piece was to allow resuming tests. Not redoing all tests, including pre-bake etc every time we fix one test in post bake or so.' and: 'an early failure should name all faults at once, not just the first. For tests I agree.' Measured on bake2: 13 finished preflights 3799 s, the gate before the bake 9 times 1498 s, the gate after it 3 times 1737 s; the last one (575 s) only because one test was parked.

## Independent review 2026-12-23 · 62ce2798c3 · review agent aa3cd63a, second look, did not build it

- reviewer: review agent aa3cd63a, second look, did not build it
- model: Opus
- day: 2026-12-23
- sha: 62ce2798c3
- verdict: land
- check: test_part_cache.py
- measured: gate on resume 575 s before; 110-190 s is an estimate for after switching on, nothing measured, lands switched off
- remaining: recording is off by default (TEST_RECORD); reads by dirfd, chdir and outside links, moved links and the rerun of red Godot tests must be cured and real strace proved before it is switched on
- source: <storage>/bake-review-1221/checks/morning/REVIEW-171-second.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Note 2026-12-24

2026-12-24, the user's rule for after the bake: every test once, then fix, find negligible or postpone each failure, rerun the single tests, land; before the bake nothing changes. Built on tools/land-single-tests-1224 @ 23bc94ab90 (land.sh --retest, tools/gate_retest.py).

## Note 2026-12-25: tried with the real strace

Branch tools/bake-171-switch-on-1225 @ b4fb2c1ff56d38037061089d302ea75229fe071b (the 1223 branch with main merged). The switch is still off.

- Godot tests: none had ever kept a list. Real strace writes the working directory on each relative read and the reader ignored it. Cured. Three
  small tests: recorded, held after a commit that touched none of their files, asked after an edit to a file they read.
- Cost of recording, the same three tests: 114 s, now 69 s with strace stopping only at the watched calls (the lists are equal), 43 s without recording.
- Python: a module's edited reads (plain, by folder handle, after chdir, by a link, by a renamed link) are asked, an unread file's edit is held.
- All 179 preflight modules, recorded and plain: the same ones red. 49 recorded. 112 were refused only because libffi reads /proc/mounts when Python
  loads ctypes, 6 for a compiled file with a platform in its name. Both cured. Of four such modules tried again two are held; the other two read the
  machine's slots in the git folder and are rightly asked.
- Left before the switch goes on, after the bake nb1300: the count over all 179 modules, the preflight twice (trial point 4), an independent review.

## Note 2026-12-25 17:30: finished with the switch off, handed over

tools/bake-171-switch-on-1225 @ bbabc5274f. Three independent looks (<storage>/bake-review-1221/review-171-c.md): LAND at 6de301ba01; the tip adds three
one-line cures that look asked for, with tests, not looked at again. No landing gate ran.
- Both readers now count every successful open for the file the kernel names (strace -y). Reviewer: as far as wrong holds go the switch may be turned on.
- Proof with real Godot tests at 6de301ba01: door_look, region, room_table recorded, all held after an unrelated change, only region asked after an edit of it.
- Python, 179 modules, vast-3990x, run times added up: plain 846 s, recording 1584 s, later 348 s (141 held). The wait there did not get shorter (83 s plain,
  120 s later): test_task_index was red on that machine and is traced each time.
- Five Godot tests, same machine, shared with other sessions: plain 200-209 s, recording 442 s, after unrelated changes 437 s with 3 of 5 held. The slowest,
  space_shell_smoke, was asked and traced.
- So the switch stays off for a gate: recording doubles a test's time and the slowest test that is asked eats the gain. Proposal, not built: record apart
  from any landing (at night), let the gate only hold.
- Left, exotic, no present test found that meets them: in a Godot test a failed lookup, a stat or an exec through an outside link into the repository that the
  test deletes or renames, or that was made under one folder name and used under another; in both readers a missing name through an older link to /proc/self/cwd.

## Audit 2026-12-30

On main with ba3f8c9c9b: a fix on a failed bake asks only the checks it concerns. The same after a good bake and a red gate is BAKE.239. Holding parts by their recorded reads stays off (TEST_RECORD): the user decides.

## Closed by the user, 2026-12-31

> close

Source: chat, session Performance tickets; the question was: May I close BAKE.171 and leave the test recording off?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
