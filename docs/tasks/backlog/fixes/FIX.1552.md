---
id: "FIX.1552"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No rule names lily_large or lily_small; lilies and the pool stand the white water lily bed, its pads read green in the game's colours, and a flat plant changes level by its longest side"}
worker_size: "medium"
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "far_levels_smoke"
requests: ["FEAT.113"]
---

# FIX.1552 — Water lilies are toy trays: replace both with a real lily bed
## Goal and scope

Request: the user, 2026-12-23, on a comparison picture of our lily_large and lily_small: "This has to go though. What is it??"
Outcome: both Kenney pads leave every rule and the release. The rules `lilies` and `pool` stand one bed of white water lilies (tevy `water-lily-pads`, CC0): 1.3 m wide in `lilies`, small enough to lie inside the rock rim in `pool`.
Colour: in the game's muted colours the new pads turn almost black (sheet lilies-near.png), so they get a lighter green of their own.
Levels: the switch reads a model's height, so a bed 5 cm high would always show its far card. Flat plants switch by their longest side, as one general rule in `NatureMeshes.lod_keys`' caller, never a case for lilies.
Scope: only the lilies. The other small plants of FEAT.113 wait for the user's answer. Needs a bake.
Source: <storage>/topics/vegetation-1221/small-plants/PROPOSAL.md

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
