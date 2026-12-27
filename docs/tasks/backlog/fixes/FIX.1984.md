---
id: "FIX.1984"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The named sides read right in a picture and the same case is counted over the map"}
topic_plan: "self"
fast_check: "a unit test on the rule"
deep_check: "views after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1983-hidden-covers-1227"
worktree: "mume3d-bf-1770"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/1983-hidden-covers-1227", "started": "2026-12-27T00:12:39Z"}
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
