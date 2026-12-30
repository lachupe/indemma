---
id: "FIX.2397"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "A push leaves out a picture only when a .glb of the pack holds the same bytes; a pull writes it back with the recorded sha256", "measurement": "The new repository's reachable size by storage/store-size/measure.py, against 7414 MB on 2026-12-30"}
worker_size: "large"
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_store_check tests.test_store_pack_push tests.test_store_upload"
deep_check: "Pull into an empty checkout from a trial store without the duplicate pictures and compare every pack file's sha256 with a checkout pulled today"
---

# FIX.2397 — The store repository is 7.4 GB and growing: stop storing pictures twice, start a fresh repository, guard its size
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
