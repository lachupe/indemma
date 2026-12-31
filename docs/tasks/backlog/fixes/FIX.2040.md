---
id: "FIX.2040"
kind: "fix"
status: "needs-decision"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"measurement": "whole-map list before and after, gains and losses named"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing", "Bugfixing laptop"]
stage: "in-progress"
branch: "fix/door-ground-bake-1231"
worktree: "mume3d-bf-2300"
stage_note: "W7: ground at doors, bake branch"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "fix/door-ground-bake-1231", "started": "2026-12-30T23:25:27Z"}
---

# FIX.2040 — At nine doorways the two rooms' records disagree about the ground's height, so the door keeps its old foot (96000|96001, 37597|37598 and seven more)
## Goal and scope

Request: found while fixing FIX.2034, 2026-12-27; filed by Bugfixing laptop.
Outcome: at each doorway both rooms' records give one height for the ground at their line; the wrong record is cured at its source.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- For each of the nine doorways the record that is wrong is named, with the reason.
- The cause is cured where the record is made, for every doorway it affects over the whole map; no guessed height, no room list in code.
- A rule test is red before and green after.
- Rooms the cause does not touch stay as they are.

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

## Found while doing FIX.2034

2026-12-27, session wall-gaps, fix/wall-gaps-1227 @ 2986aaab73. The reliefs of the two rooms do not meet at the line: 96000|96001, 37597|37598, 34374|38534, 34276|38018, 34061|34062, 37316|37756, 7989|7990, 8020|99001, 8044|18155. Whose record is wrong is not found. Nothing seen in the game yet: first a picture of each. Wanted: the record that is wrong is named and cured at its source; no guessed height. List and scripts: <storage>/bugfix-1226/2034-findings.md, wall-gaps/.

## Note 2026-12-27

Diagnosis only, nothing built: three causes, no wrong record found. Findings: storage/bugfix-1226/2040-findings.md

## Diagnosis 2026-12-27 (session water-course)

No wrong record at any of the nine. Six are secret doors (96000|96001, 34374|38534, 34276|38018, 37316|37756; probably 34061|34062, 37597|37598): the secret way's ramp is kept in hr, the doorway stage (walk_line.crossing()) reads only rl. Lead's decision: build that cure once hr is confirmed for the six; an unfound secret door must look exactly as today. The other three are an open-air room beside a house: 7989|7990 has a real step (the words name steps), 8020|99001 differs by 0.31, 8044|18155 by 0.45; not part of this cure. Findings: <storage>/bugfix-1226/2040-findings.md.

## Note 2026-12-27

Secret-door cure not built: reading hr in the bake would lift five unfound doors (0 to 4.6). Cause confirmed for all six secret doors. Options in storage/bugfix-1226/2040-findings.md

## Decision of the lead 2026-12-27

hr holds the secret ramp in all six rooms (8 on the map). Reading it in the bake would lift the door before it is found and give it away, so the cure moves to the client: the doorway's pieces are lifted when the way is found, by the ramp BuildingIndex.approaches() adds. Branch fix/found-door-foot-1227. No bake.

## Note 2026-12-27

Pictures of 96000|96001 and 34061|34062: a found secret door already stands on the floor its ramp reaches, so no client lift was built. 34061 shows an open doorway while the secret is UNFOUND. Details in storage/bugfix-1226/2040-findings.md

## Result 2026-12-27: secret doors are no fault

Pictures of 96000|96001 and 34061|34062, unfound and found: a found secret door stands on the floor its ramp or stairs reach; nothing is to be lifted, no code changed. 34061 west unfound shows an open doorway and the upper door: given to FIX.2083. Not pictured: 37597|37598, 34374|38534, 34276|38018, 37316|37756. What is left of this ticket: 7989|7990, where the words name steps (1.93), and 8020|99001 (0.31) and 8044|18155 (0.45), not seen in a picture.

## Worker W7, 31 Dec

Three pairs left, all in frame rivendell-2. 7989|7990: real, seen in a picture from 7989 - a stone wall about 1.9 high fills the lower half of the doorway (floors -1.93 and 0; walk_line.crossing() gives no line above 0.3). The room words say steps ascend to the house, so the step is true and steps at the doorway are what is missing: needs the user's decision. 8044|18155 (0.43/0): level as seen from 18155, the view from 8044 was filled by a bush. 8020|99001 (0.31/0): shut doors on both sides, no step or wall seen. Nothing built.

## Note 2026-12-31

31 Dec, decided by the Bugfixing session from the room words (no question to the user): at 7989|7990 the words say steps ascend to the house, so the height is right and the doorway needs steps, not another ground. All three pairs left lie in rivendell-2, whose valley is rebuilt on feat/733-open-valley-1230 for the 13:00 bake of 31 Dec: look at the three doorways again on that bake, then build the steps by a rule (a level door between open air and a house whose floors differ by more than one step gets steps), if they are still missing. 8020|99001 (0.31) and 8044|18155 (0.45) show no fault in the pictures of W7.
