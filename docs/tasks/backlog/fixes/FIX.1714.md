---
id: "FIX.1714"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.1714 — A miniature house stands with its back to the way that enters it: the ruined cottage 2227 blocks its own entrance from 2224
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

## Finding 2026-12-25

Measured for FIX.935 on main 56b35d0fab (tools/model_door_check.gd): the way 2224:south|2227:north is walled. The miniature of space:a-ruined-cottage is drawn at 0.44 of full size; its model (Roof_2227/TurfModel, Ruined_Stone_Cottage) reaches back to z 887.04, and 2224's window at z 888 lies inside it. The model's door is on the opposite side. Built by MapRoof.build_turf_model() (map_roof.gd:384), placed by LocalSpaceRoot.configure() from layout.frame_transform. Owner of the turn: the frame in the bake or layout; no fact row names it yet. Wanted: a miniature's model turns its door to the way that enters it, as a rule for every miniature. Findings: <storage>/topics/bugfixing-1224b/935-findings.md

## Looked at 2026-12-25: not reproduced

The picture of room 2224 on the 11:00 bake shows the ruined cottage 2227 with its door facing the viewer. The report came from the sight rays of FIX.935: they start behind the miniature, because the way window sits at the south edge of the cell. The worker's count: 117 houses all front to a way out of their house. No code changed. Proposed for closing as not reproduced.
