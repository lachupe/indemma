---
id: "FIX.2190"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "97313 south shows something behind its doorway"}
topic_plan: "self"
fast_check: "face_opening_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it. Similarly, caves, entrances - check all assigned tickets", "day": "2026-12-30", "source": "chat with the Bugfixing session, about 22:00", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
---

# FIX.2190 — An underground doorway opens onto nothing (97313 south), and face_opening_smoke is red on main
## Goal and scope

Request: found on 2026-12-28 while testing FIX.1985; no words of the user.
Fact: tests/face_opening_smoke.gd, check 'no underground doorway opens onto nothing', names 97313 south; the same with src and tests of origin/main 98a5503365.
Outcome: the open doorway at 97313 south shows the room, a passage or dark behind it, never the void; the test is green on main.

## Acceptance

- Which landing turned the check red is named (nb5 or a later one), and why.
- 97313 south shows something behind the doorway in a picture; the same case is counted over the map and cured by a rule.
- face_opening_smoke is green without a changed expectation, or the reason for the change is written down.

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

## Decisions and evidence

28 Dec: needs a bake. 97313 stands indoors on a stated hillside, gets no floor grid and lies flat at -1.533 beside neighbours at 0 (since FEAT.844 in nb5). By reading, FIX.2181 (fix/dum-khazdul-grade-1228 @ dc537ab62a) cures it; not proven by a bake. After that bake: face_opening_smoke green and a look at 97313 south, then close. See storage/topics/bugfixing-1224b/2190-findings.md.

## Note 2026-12-30

Checked on the new map (main dd87acf460, 2026-12-30): face_opening_smoke is green without a changed expectation (run scratch-bf-check-main-1230-1230-220714-1279941), and the picture of 97313 south shows the lit room and its stair behind the opening (storage/topics/bugfixing-1230/caves-sheet-1.jpg). The red came with nb5 (FEAT.844: the room lay flat below its neighbours); the grade of Dum Khazdul (FIX.2181) and the ramp's closed sides (MAPEDIT.1625, d07e44a67f) cured it.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it. Similarly, caves, entrances - check all assigned tickets

Source: chat with the Bugfixing session, about 22:00. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
