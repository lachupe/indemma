---
id: "FEAT.925"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No changed cave gains a census fault; neighbours, doors, stairs and hidden ways keep their place", "visual": "About 12 rooms, map view and low view, one or two a connection type"}
worker_size: "large"
topic_plan: "self"
fast_check: "tests of the size layer and the cave shell on made-up caves"
deep_check: "every changed cave built in memory before and after, hidden patches included: the cave shell census finds no new fault"
---

# FEAT.925 — Caverns at the size their words give: higher roofs, wider halls, every connection sound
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

## Request and plan 2026-12-31

The user, 2026-12-30: "One general remark about caves I think they are too small. Too narrow. Most of the time." 2026-12-31: "Yes, please, prepare a plan to make caverns bigger. Be careful in places, where caves and caverns connect to the other rooms etc"; on the plan: "Start building". Plan: indemma-knowledge proposals/cave-sizes-2026-12-31/PLAN.md. Tunnels, Moria and halls set by hand stay as they are.

## Pictures

Capture rooms: 16511 116772 119235 115848 118889 115435 8104 118902 112148 117193 552 116201

## Acceptance

- The halls of data/world/readings/cave_sizes.json have the roof written there, and the wide ones fill their cell (15 of 16 units). - No cave gains an open edge, a blocked way, an uncut exit or a hole in a roof against the bake before. - Tunnels keep their width and height, and a hall's way into a tunnel is as wide as it was. - No stair up ends in mid-air under a raised roof. - The user has looked at the finished pictures of the rooms named under Pictures.
