---
id: "PERF.316"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.316 — With Discovery on, the surroundings of a town or cave are gone for seconds after every room found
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

## Note 2026-12-31

2026-12-31, main 2081f0838b, the same walk as PERF.317 at one step per 0.4 s with the worker on: after a room is found the surroundings (InstanceSurround) are gone for 1.6 s in the median and 17.4 s at most, since the key holds DiscoveryPolicy.map_revision: every find clears them and drops the unfinished job, and the job takes about 0.6 s. 100 of 106 key changes left nothing standing. Gathering is cheap (median 5 ms). Older than PERF.315, which cured only the ways out in sight. Direction: the old body stands until the new one is ready, one job at a time, the newest state next; the room found must not stay covered by the old rock or ground meanwhile. Needs pictures before and after.
