---
id: "FIX.1984"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The named sides read right in a picture and the same case is counted over the map"}
topic_plan: "self"
fast_check: "a unit test on the rule"
deep_check: "views after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
track: "House kit track"
user_word: {"quote": "Please, go over status board questions, alerts and similar. Close, remove, finish everything that is not relevant any longer", "day": "2026-12-29", "source": "chat with session Orga Small; applied to FIX.1683 (neither fault shows, checked 12-26) and FIX.1984 (no fault for a player, checked 12-27)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-29"
---

# FIX.1984 — 117690 north: no lower wall under the higher of two roofed rooms
## Goal and scope

Request: found by the bug fixing session on 2026-12-27; no words of the user. Details in the notes below.
Outcome: the side between two roofed rooms on different floors is closed from the lower floor up.

## Acceptance

- 117690 north reads closed from the lower floor up, from both rooms.
- The same case (two roofed rooms, FACE_STEP or more apart, no lower wall) is counted over the map.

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

## Found while curing FIX.1977

117690:north|117694:south, both rooms roofed, floors 0.7 and 4.7: only the higher room's courses are laid (feet 3.21 and 4.35), because 117690 is neither fronted nor housed in tiers() (bake/side_pieces/side_kits.py). The strip from 0.7 is left to the run-time face; whether that face is drawn is not checked. Count the same case over the map first. Source: storage/topics/bugfixing-1224b/1977-findings.md.

## Evidence

2026-12-27: three sides on the map (117690 north and east, 117697 north), all 'no exit', all in Bree's miniature. Pictures from both rooms: a whole wall stands, nothing to see through. No fault for a player; no code change. Close on the user's word.

## Question for the user

- Close as no fault?

## Closed by the user, 2026-12-29

> Please, go over status board questions, alerts and similar. Close, remove, finish everything that is not relevant any longer

Source: chat with session Orga Small; applied to FIX.1683 (neither fault shows, checked 12-26) and FIX.1984 (no fault for a player, checked 12-27). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
