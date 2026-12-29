---
id: "FIX.2280"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "8f59f5a22b0f 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2280 — Fountains and basins of Lorien and the Ingrove have faces turned inside out: bits of the bowl are missing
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

Found by the House kit partner (HKP-S9-1 to S9-4, storage/topics/house-kit-proofread-1229/findings.md); measured by the House kit session on c8e0764eb1, triangles turned against their own normals: lorien/stone-fountain 124 of 1470 (longest edge 6.26 m in a 7 m model), lorien/stone-basin 24 of 734, vale_village/fountain-basin 72 of 726, lorien/gate-landing and gate-far 2 each. All are drawn from one side. Causes: Part.round() in ring_parts.py turns the second strip round where a profile runs back down; basin() in ingrove_props.py passes an unreversed ring; the S-shaped cheek of the Lorien gate is filled as a fan. S9-4 (two see-through panes in one plane in the Lorien shrine) was not measured. A test over all house_parts for triangles turned against their normals would catch the class. For the next worker on house parts, not in the 1229a bake unless it is ready.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
