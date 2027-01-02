---
id: "FIX.2576"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2576 — The game can crash (signal 11) when a wall piece is cut on a background thread as a room loads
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

## Evidence 2027-01-02

Seen once, in an off-screen capture of main c625f2ff3c (RTX 3060 Ti, Forward+), on the first room after the start, 118003 (Quiet Glade), while its land was built: first 'ERROR: /root: The caller thread can't call the function propagate_notification() on this node', then signal 11. Both backtraces are the same worker: way_object.gd:1707 cut_to_window, side_kit_draw.gd:181 ended_square, :170 cut_module, :162 _cut_into, workers.gd:92 _timed. So a wall module cut off the main thread. Memory was short at the time (swap 6.3 GB, 4 GB free), which may matter. The same list's second half ran to the end in a new process without it; a retake of the same first views is running and shows whether it repeats. Cause not known. Log: storage/topics/crash-wall-cut-0102/godot-first-run.log.
