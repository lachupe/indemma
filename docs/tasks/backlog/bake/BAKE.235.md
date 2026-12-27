---
id: "BAKE.235"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "A change of rooms.var that alters no tile leaves room_tiles.bin the same, byte for byte"}
worker_size: "small"
fast_check: "test_room_tiles.py"
deep_check: "room_tiles_smoke and prop_prefabs_smoke on a fresh bake"
requests: ["PERF.238"]
---

# BAKE.235 — room_tiles.bin of 8te no longer holds the sum of rooms.var: the client takes it from manifest.json of step 9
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

## Note 2026-12-27

Accepted by the bake lead (Orga) on 2026-12-27 as an exception to bake rule 2.5: produce.py stores the sum of rooms.var and export.py writes it into room_tiles.bin; the client compares it before it uses the baked prop list and appearances (PERF.238, PERF.280). Effect: a change of rooms.var that alters no tile rewrites the 35 MB file. Wanted: the client takes the sum from manifest.json of step 9, and the row in part 10 of docs/contracts/bake-rules.md goes.
