---
id: "FIX.2168"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2168 — Swapping in a sharp texture holds one frame 250-480 ms when the machine is short of memory: its picture data is read back from swap on the main thread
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

## Measured 2026-12-28

Final version of PERF.278 (f58c89ab81) on Full, arch at load 12-14 with about 15 GB of swap in use: frames 6396, 6399 and 6483 took 279, 442 and 274 ms, of which textures 251, 412 and 251 ms, waiting on the disk (folio_wait_bit_common) 233, 393 and 243 ms. On c920f1f81c the longest swap took 5 ms. Likely, not proven: TextureStream keeps the sharp pictures in main memory for the whole session, the system swaps them out, and ImageTexture.set_image reads them back on the main thread. Idea: a worker touches the picture's data before the swap is queued. The shader warm-up waited 350 ms the same way, so part of it is the machine, not this code. Log: <storage>/topics/room-data-1227/look-278/numbers-land-full/render/godot.log
