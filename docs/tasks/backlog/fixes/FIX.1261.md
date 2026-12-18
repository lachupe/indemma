---
id: "FIX.1261"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1261 — godot_slot.sh grants a slot while an --exclusive run holds the machine (test_exclusive_waits_for_all_and_keeps_others_out red under load)
## Goal and scope

From the coordinator, 2026-12-18: tests/test_godot_slot.py test_exclusive_waits_for_all_and_keeps_others_out failed in land-fix1260's gate under load ("later started 1.8 s before whole ended": a slot granted while an --exclusive run held the machine; log `<storage>/tmp/indemma-gate-1593604/python/test_godot_slot.py.log`). It passes alone on main 19795cbd5f. Find the race in tools/godot_slot.sh's exclusive hold and close it at the source, so no slot is granted while an exclusive run holds the machine, whatever the load. The test stays; a timing margin is not a fix.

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
