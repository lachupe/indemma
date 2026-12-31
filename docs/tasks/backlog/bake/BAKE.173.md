---
id: "BAKE.173"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["Bake workers and the Bake session"]
review: {"reviewer": "Fresh reader of the look-ahead (Bake workers, laptop)", "day": "2026-12-22", "sha": "057dc7ed04", "verdict": "land", "check": ["test_look_ahead.py"], "measured": "no speed claim; the look-ahead and landing modules green at 057dc7ed04; the box probe on the test machine returned 0", "remaining": "sums of the real store and folder before and after at the first red bake; land.sh --sha with --no-tests or --dry-run asks for the disk floor without stopping a look-ahead", "source": "<storage>/bake-review-1221/checks/bake173/REVIEW.md, Second read", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1"}
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.173 — A bake goes on past a red check and names every fault in one run: on 22 December one package stopped seven times in seven hours, each time for the next fault
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Goal and acceptance

Measured in bake1300 (<storage>/packages/bake1300/steps.log), 11:36 to 18:18, 402 minutes: six preflights about 189, seven bake attempts with their gate about 115, waiting for repairs and small things about 98. Seven red stops, five causes: checks of the data in 7y, 7s and 10; a crash in 8f; one unsteady Godot test, twice. The three checks were all in the map edits and code of the FIRST attempt, but the bake stops at the first red one, so each cost a round of its own. Outcome: a step whose output is whole but whose check is red marks the bake red and the bake goes on to its end; a crash stops only the steps that read its output. At the end the runner names all faults together, with the step and the rooms. Never placed, never published, never pushed while one is red. After the repair only the steps whose inputs moved run again (kept results, as today). The release gate and the final checks run too, for their faults, also on a red bake. Acceptance: a made-up recipe with red checks in two steps and a crash in a third reports all three in one run, places nothing, and after a repair of one reruns only what reads it; a red step's kept result is never taken as proven; docs/contracts/bake-rules.md states the rule. First a page of at most 40 lines: which checks may be passed over, and which reds make later steps meaningless.

## Changed after the user's objection

The user, 2026-12-22 about 18:30: 'If we let it run to the end, it will make restoring and resuming at least hard or even impossible'. Right: the store (pieces.sqlite, 9.2 GB) is one file, written in place, without a copy; steps after a red one would write results of faulty data into it, and only the change detection would clean them out. So the real bake does NOT go on. It stops at the red check exactly as today, with its folder and its store untouched, and resumes as today. Instead a LOOK-AHEAD starts: the store and the run's folder are copied (46 GB were free; the disk has no cheap copies), the rest of the steps run on the copy only to name further faults, then the copy is deleted. Nothing of the copy ever comes back: no piece, no kept result, no stamp. This replaces 'the bake goes on' in the goal above. Acceptance added: store and folder of the real run are byte for byte the same before and after a look-ahead; it stops at once when a resume or a landing starts; it starts only with enough disk and memory free; faults in steps that read the red step's output are marked 'may follow from the first'. To solve: a step's done.json names its store (_store_id()), a copy must not make every step run again.

## Independent review 2026-12-22 · 057dc7ed04 · Fresh reader of the look-ahead (Bake workers, laptop)

- reviewer: Fresh reader of the look-ahead (Bake workers, laptop)
- day: 2026-12-22
- sha: 057dc7ed04
- verdict: land
- check: test_look_ahead.py
- measured: no speed claim; the look-ahead and landing modules green at 057dc7ed04; the box probe on the test machine returned 0
- remaining: sums of the real store and folder before and after at the first red bake; land.sh --sha with --no-tests or --dry-run asks for the disk floor without stopping a look-ahead
- source: <storage>/bake-review-1221/checks/bake173/REVIEW.md, Second read
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Audit 2026-12-30

Done: bake/look_ahead.py; it ran on the red bakes of 12-29 and 12-30 and listed their faults. <storage>/bake-improve-1230/audit/A.md

## Closing reason 2026-12-31

On main (bake/look_ahead.py); it ran on 31 December and named the faults after a red step.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
