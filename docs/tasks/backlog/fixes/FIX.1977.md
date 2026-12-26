---
id: "FIX.1977"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1977 — A lower wall under a higher floor stops at one module height and leaves a gap on taller drops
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

## Found while curing FIX.1907

Where the floors of two rooms on a shared side stand far apart, the lower wall course is min(module height, drop) tall (the fronted case of tiers() in bake/side_pieces/side_kits.py, FIX.1754 and FIX.1920). A drop taller than the module leaves a gap under the upper course. An offline lay on an old world counted about 66 keys, mostly underground, e.g. 60217:south|60235:north (floors 0 and 7.667). Related, cause not looked into: 117690 north, both rooms roofed, floor 0.7, the laid course starts at 3.2 on u 0..4 and at 4.35 on the rest. FIX.1907 already covers the whole drop for a house over an open street (housed). Source: storage/topics/bugfixing-1224b/1907-findings.md.
