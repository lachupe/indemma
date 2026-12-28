---
id: "FIX.2190"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "97313 south shows something behind its doorway"}
topic_plan: "self"
fast_check: "face_opening_smoke"
deep_check: "landing gate"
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
