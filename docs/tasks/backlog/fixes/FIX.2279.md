---
id: "FIX.2279"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2279 — Hobbit houses seen from afar have wood-tinted window panes; three lesser faults in the Hobbit and Bree tools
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

## Findings

Found by the House kit partner (proofreader slice 7), details in storage/topics/house-kit-proofread-1229/findings.md, HKP-S7-1 to S7-4. 1) read in the code and holds: hobbit_plans.py SURFACES gives walls/far's accent surface, which holds only the dark far windows, the timber material, so distant panes take the wood's tint and grain; mend together with HKP-S1-3 (an empty near level). It touches hobbit_plans.py, which feat/hobbiton-small-1228 also changes: do it after that branch. 2-4) latent today, not repeated: a door off the front ignores its turn, bree_small.py trusts rooms[0] to be the ground storey, hobbit_capture.py does not restore model_stand_ins.json after an error.
