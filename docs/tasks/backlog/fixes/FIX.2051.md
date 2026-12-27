---
id: "FIX.2051"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "In Dunland 116170 grass between rose rows, with 14337 still growing grain in the eastern half."}
worker_size: "medium"
requests: ["FEAT.736"]
---

# FIX.2051 — Keep crop rows and sheaves on their own side of a shared land cell in the Rose Garden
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

## Request link 2026-12-27

Found in game preview. data/overlays/layout_hand.json splits the cell between Rose Garden 116170 (west) and Fields of Hay, Barley and Oats 14337 (east). data/world/cover.json gives 116170 grass 1.0 but no cell. 14337 owns all [682,420] at crop_grain. Respect actual bounds for texture and cover props, including sheaves. Preserve room layout and nearby crops. Evidence in <storage>/trees794/live/garden.md and shots/rose_close.png.

## Note 2026-12-27

User: “Yes, please fix the Rose Garden too. Can we see it with proper grass between the rows? And check what the laptop says about the new bushes. Keep working! Though, this sharing of growth was also the concept - cells share, to make it less square”. Preserve shared growth and soft transitions. Keep deliberate rows and sheaves on the grain side.

## Note 2026-12-27

Capture rooms: 116170, 14337
