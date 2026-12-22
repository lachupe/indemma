---
id: "PERF.206"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.206 — The forest's standing frame: 26 to 37 ms while the graphics card needs 7 to 10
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

## Evidence, 2026-12-22

From the drawn walk and the pixels probe of 2026-12-22, desktop card, Full. Standing in the forest (6321 and on): median frame 26.1 / 36.9 / 36.3 / 28.6 ms, main thread held 18.5 to 25.3 ms, GPU 7.3 to 10.8 ms. Standing in Bree: 6.0 to 13.7 ms. Main-thread scopes of the forest leg, ms (main cold, main warm): explorer.dial 1393 / 1826, land 941 / 1323, fill.ladder 658 / 906, crowd 698 / 891, fill.ahead 640 / 728, fill.warm 431 / 534. explorer.dial runs every frame (map_explorer.gd, dial.follow) and is the largest. A lead: at Old Forest Road 8778 the frame fell by itself from about 30 to 13 ms and the GPU from 11 to 7 ms, in the middle of the probe's hide_trees row, minutes after arriving; 3 draws and 246 triangles went with it (<storage>/perf/window-1222/pixels/godot.log). Something runs on after arrival, on both sides, and then ends. Find it first. Goal: a settled frame within seconds after arriving, and no work in a standing frame whose inputs have not changed.

## Which run counts, 2026-12-22

Two C++ builds ran beside the walk from 07:16 to 07:26: the undisturbed run is main cold. Standing in the forest: 26.1 ms a frame, main thread held 18.5 ms, GPU 7.3 ms. Standing in Bree 6.0 ms, in the start halls 8.0 ms. The 36 to 37 ms come from the disturbed runs.
