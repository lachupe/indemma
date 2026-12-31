---
id: "BAKE.224"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close", "day": "2026-12-31", "source": "chat, session Performance tickets; the question was: May I close the bake tickets BAKE.137, BAKE.159, BAKE.224 and BAKE.247?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.224 — Step 5 builds the same rooms, bridges and constraints twice, and parses the marked edge table once more just before deleting it
## Goal and scope

Proposed by Performance on 2026-12-27, asked for by the user: "Align with performance session on codex. It had some performance ideas for bake."

- `bake/land/land_features.py` (stage_rooms) and `bake/planes/room_planes.py` build the same rooms, bridges and constraints one after the other: 8.6 s and 10.1 s in step 5 of the run of 2026-12-26 23:56. Build them once and hand an unchangeable view to the second reader.
- `bake/land/world_bake.py` reads the marked edge table for the side plan and opens it again just before it is deleted: hand the marks on instead.

Expected, not measured: 4 to 8 s and 1 to 3 s.
Depends on: BAKE.219 and BAKE.220 (same files).

## Acceptance

- Every file of step 5 and every piece it writes keep their bytes, cold, resumed and with kept pieces.
- Each piece still records the files and pieces it read; no part hands a value on that a later pass changes.
- Active bridge plates and gem beds outside the map are checked by name.
- Seconds of both laps before and after, three alternating runs, with the load.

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

## State 2026-12-30

Built on perf/bake-241-1230: the planes stage is handed the paired rooms (bake/planes/land_features.py paired_rooms()) and no longer builds all constraints again. Gem beds and active bridges are checked by name in tests/test_socket_bed.py. Left open on purpose: the marked edge table is still parsed a second time (at most 0.7 s, and it would wake step 7s), and three alternating runs were not made.

## Closed by the user, 2026-12-31

> Close

Source: chat, session Performance tickets; the question was: May I close the bake tickets BAKE.137, BAKE.159, BAKE.224 and BAKE.247?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
