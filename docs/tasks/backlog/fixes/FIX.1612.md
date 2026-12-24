---
id: "FIX.1612"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "CodeKey passes under a simulated 4 ms clock"}
topic_plan: "self"
fast_check: "test_bake_manifest"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer b6-small", "day": "2026-12-24", "sha": "b99291f62565", "verdict": "land", "check": ["test_bake_manifest.py"], "source": "storage/topics/bugfixing-1223/review-b6-small.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1612"]
stage: "handed-over"
branch: "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743"
worktree: "mume3d-bf-1612"
stage_note: "In the joint branch of five (1597 1616 1612 1127 1611), landing gate green 2026-12-24 on the rented machine, no bake needed."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1612", "branch": "fix/bugfixing-batch6-b-1224@9c6abc1de00a4f1160aa4babaf4b34dd613cb743", "started": "2026-12-24T10:34:38Z"}
---

# FIX.1612 — test_bake_manifest CodeKey fails now and then on the rented machine: two same-size writes in one clock tick
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The test does not depend on the file clock, and it is known whether a real bake can keep an old key after a same-size edit in one tick.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The CodeKey test passes with a coarse file clock and still fails when the key misses a change.
- The findings say whether a real bake can keep an old key this way.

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

## Finding 2026-12-23

CodeKey.test_an_imported_file_changes_the_key_and_another_does_not failed once in the rented gate of fix/road-into-bree-1223 @ 87b343a3b7; quick_gate filed it as waiting for the bake, which it is not. The test writes deep.py twice with the same size; when both writes fall into one tick of the file clock, the file's stamp is the same and the key does not change. The review reproduced it with a simulated 4 ms clock (264 of 300 runs fail), 0 of 200 on arch; that the rented machine has such a clock is inferred, not measured. Wanted: the test does not depend on the clock (another size, or an explicit time stamp), and a look at whether a real bake could keep an old key after a same-size edit within one tick. Source: storage/topics/bree-finish/1223/road-into-bree-review-2.md.

## Independent review 2026-12-24 · b99291f62565 · fresh reviewer b6-small

- reviewer: fresh reviewer b6-small
- day: 2026-12-24
- sha: b99291f62565
- verdict: land
- check: test_bake_manifest.py
- source: storage/topics/bugfixing-1223/review-b6-small.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
