---
id: "BAKE.158"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "seconds of the landing's spec phase with more than five files, against 77 to 91 a file"}
topic_plan: "self"
fast_check: "tests/test_place_by_hand.py"
deep_check: "next package with map edits"
landed: "352e8be0e945 2026-12-23"
review: {"reviewer": "Fresh reviewer of the laptop session (final branch)", "model": "opus", "day": "2026-12-22", "sha": "c33611c25b", "verdict": "land", "remaining": "by reading only; the merged branch's Python modules, rehearsal and bake follow", "source": "<storage>/bake-review-1221/checks/night/FINAL-REVIEW.md", "topic": {}, "recorded_by": "unregistered", "landed": "352e8be0e945 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.158 — The landing asks Godot two or three times for every changed map-edit file, one file after the other: about 80 seconds each, 27 files on 22 December
## Goal and scope

Request: the user, 2026-12-21: "My wish would be that it runs in 30 seconds. I know this is not possible, but right now landing some 10 tickets takes 4 hours."
Found by the Bake session on 2026-12-22, when the coordinator asked whether a rule of the tool skips files that are applied already. None does.

Before the bake the landing writes every changed map-edit file (`tools/place_by_hand/*.json`) into the hand layer again: `phase_specs()` in `tools/land_package.sh` takes the list from `place_by_hand.py changed` (every file that is new or changed between
base and head, `changed_specs()`) and runs `place_by_hand.py apply --force` for each, one after the other. It never asks what the layer holds already; the branch that made the file has applied it as a rule.
Each apply asks the layout through a Godot process of its own, up to four times: the rooms' keys (`stable_keys()`), the base of the moved rooms (`bases()`), the middle of a front room (`placing`), and the check after the write (`guard()`).
Each process loads the whole map and lays it out.

Measured from the file times of four packages: 77 to 91 seconds a file (16 to 21 December, 1 to 4 files each). The 13:00 package of 22 December has 27 files: about 40 minutes before its bake starts.

Outcome: the time of this phase hangs on what is really new, not on the number of files. Two parts that go together:
- A file whose statements the layer holds already (`drift()` finds nothing, no Godot needed) is not written again. All such files are checked together in one process: base, lost lines, clashes. One that fails the check is applied in full, because another branch of the package may have moved
  a room's base.
- The others keep their order and ask one Godot process that stays and reads the layer again for each question.
Not in scope: which files a landing takes (`changed_specs()`), and the words of the specs.

Depends on: none. Constraints: FIX.501 (a line's `was` is the base the layout gives), FIX.567 (a cut-off apply leaves the layer as it was), FIX.270 and FIX.593 (what a forced apply keeps and takes), MAPEDIT.1432 (separated exits).

Fact and owner: hand.model and the hand layer's writer `tools/place_by_hand.py` stay as they are.

## Acceptance

- A package whose changed files are all in the layer already starts Godot once in this phase and leaves the layer byte for byte as it was.
- A file that is new, or whose room's base another branch moved, is applied as today, in the given order; the layer is byte for byte the one today's tool writes.
- The log says for each file: held already, or applied.

## Validation

Named checks: a test of `place_by_hand.py` with a probe that is made up: a held file asks nothing, a moved base makes the file apply, the order stays.
Measured: seconds of the phase in the next package with more than five files, against 77 to 91 a file.

## Decisions and evidence

- 2026-12-22, Bake session: a proposal; nothing is built. A skip by a sum of the file alone is no way: the layer may have been changed since by another branch.

## Handoff / resume

Updated: 2026-12-22 09:12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker, after the bake's own cuts
Blockers / unverified: how the 80 seconds split between the four questions is not measured

## Relation to FIX.1479

FIX.1479 leaves specs out of the apply because their owner states them as applied; this ticket decides it from the layer. Keep both tickets: that one is a stopgap for one package, this one is the rule. Building this removes --specs-applied, its queue option and the kept list. One correction to the scope: drift() does ask Godot once, for the rooms' keys (stable_keys()); data/map/rooms holds the same keys as text.

## Preflight half built

2026-12-22 16:38: place_by_hand.py check takes all map edit files and loads the map once; branch perf/bake-158-one-map-check-1222 @ a2fec00156. Measured in bake1300: 26 files x 72 s, about 25 of 33 minutes, in each of its preflights. Tests with a made-up layout green (place_by_hand 43, preflight 16, specs_apply 2). Open: one real run on the 26 files, its reports compared with the kept ones of the package; the apply half.

## Review and repair

2026-12-22 16:45: a DeepSeek review found that two specs of one name would share one report, so a lost line could be missed. Repaired in 7e458ad274 with a test (refused before the map is loaded). It found the reports equal to the single ones by reading; the comparison on the real map is still open.

## Second review

2026-12-22 17:19, Bake workers, by reading: LAND for 7e458ad274. Seen, not new: the preflight counts STALE and LOST OR CLASH lines and ignores the exit code, so an UNBOUND hand space does not fail it although the tool calls it an error. To be closed with the apply half.

## First real run

2026-12-22 18:24, preflight of bake1300: the 26 map edit files asked in one map load, all reports written at 18:27:02; before, 26 loads took about 31 minutes. The 26 summary lines (stale, lost, clashing, exits that do not meet) are the same as in the two preflights before. The apply half has not run on the real map yet.

## Measured preflight

2026-12-22 18:29, bake1300: the whole preflight PASSED in 257 s (18:24 to 18:29) with the 26 map edits checked in one map load; the earlier passes of the same package took 1971 to 2081 s. Longest parts now, side by side: Python modules 253 s, sides 211 s, rehearsal 172 s.

## Note 2026-12-22

Apply half on the real map, 2026-12-22 21:46, by Bake workers: the 26 map edit files of bake1300 in one call on the merged branch: exit 0 in 841 s; 22 held already, 4 applied (bree_hill_1129, hand_20261107_barrows, mapedit_20261221_models_ui, mapedit_20261221_moria_pass). Three evidence texts of layout_hand.json moved, nothing else. Where the time goes, counted from the code, not measured per start: the layout is asked once for all files and once more after each applied file (up to 5 starts), and each applied file asks for its bases and its check on its own (the rest); at the 72 to 91 s a start of the earlier packages that is about 10 starts. The 22 held files cost no start of their own. The four are applied because the layer holds newer hand work beside their older statements, so they are applied in every landing that names them; a staying Godot process would save most of what is left. Compile and architecture smokes green (8a9ec177e5).

## Independent review 2026-12-22 · c33611c25b · Fresh reviewer of the laptop session (final branch)

- reviewer: Fresh reviewer of the laptop session (final branch)
- model: opus
- day: 2026-12-22
- sha: c33611c25b
- verdict: land
- remaining: by reading only; the merged branch's Python modules, rehearsal and bake follow
- source: <storage>/bake-review-1221/checks/night/FINAL-REVIEW.md
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
