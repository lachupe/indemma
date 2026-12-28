---
id: "FIX.2129"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2129 — Signal 11 in a picture run while land builds: tile_store.gd section() read from a pool thread (seen once, memory low)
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

## Crash seen 2026-12-27

seen once, memory low (available_mb=540 at view_shown). Cause unproven; not fixed; unassigned. Log: /home/aza/mume/storage/rented/results/probe-2011-models-1227-1227-145404-2352915/run.log Run: picture run on the rented machine, branch probe/2011-models-1227 @ e4475aa12c179e13c7844183a0526b27690aa76f (a print-only probe), during #view while "Building the land: 172 rooms". ``` ERROR: /root: The caller thread can't call the function `propagate_notification()` on this node. Use `call_deferred()` or `call_deferred_thread_group()` instead. at: propagate_notification (scene/main/node.cpp:2578) handle_crash: Program crashed with signal 11 Engine version: Godot Engine v4.7.2.stable.official (ed1daf0bf001b61586d9930840f2f1394092c079) GDScript backtrace (most recent call first): [0] section (res://src/shared/map/tile_store.gd:248) [1] _whole_tile (res://src/runtime/rooms/room_fill.gd:658) [2] _read_at (res://src/runtime/rooms/room_fill.gd:818) ``` FIX.855 is another crash; its record says the propagate_notification ERROR line is the crash handler printing from a pool thread, so that line is not the cause.
