---
id: "FIX.2016"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "21229, 5862, 98802 looking north: whole trees, no smooth green shape"}
topic_plan: "self"
fast_check: "tests/far_levels_smoke.gd"
deep_check: "tests/far_levels_smoke.gd"
landed: "3656d41d3989 2026-12-28"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["wood_crowns_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "3656d41d3989 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2016 — Smooth green blobs float among the trees where a tree's model should be (21229, 5862, 98802)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- It is proven whether the blobs are models still loading or stand-ins that never go.
- 21229, 5862 and 98802 north show whole trees and no smooth green shape; no stand-in is left on the map once a view has settled, counted over the pieces.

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

## Evidence

Pictures of main c7a5ea6b09, rented machine, eyes north, taken after the capture reported tiles idle and shaders ready: storage/topics/bugfixing-1224b/seen-main-c7a5/t1779-21229-0.png, t1779-5862-0.png, t1779-98802-0.png, close-ups in zoom.png there. Flat green rounded shapes at crown height, several trees away. They look like the broadleaf stand-in shape of src/runtime/render/stand_ins.gd. Open: is it a model still loading on a busy machine (then the capture must wait for it), or one that never replaces its stand-in in play? Prove which first.

## Cause

Proven by node probe (storage/topics/bugfixing-1224b/2016-findings.md): neither slow loading nor a stuck stand-in. The blobs are the hung wood crowns: wood_crowns.gd crown_piece() still draws the placeholder ball TerrainDressing.crown_mesh(); FIX.398 replaced that ball by leaf masses (tree_leaves.gd) and WoodCrowns was not moved over. Up to 1323 rooms with a crown tier and 1456 deep-wood rooms. Cure approved by Bugfixing: the hung crown takes the leaf mass too; pictures and cost decide.

## Judged 2026-12-27

Accepted by Bugfixing, in independent review (63).

## Independent review 2026-12-27 · 3830c87361fe · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 3830c87361fe
- verdict: land
- check: wood_crowns_smoke
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-63.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Open measurement

Review 63: the build time of a wood room where crowns miss was read, not measured (at worst 5 to 10 missing crowns in one main-thread piece). Measure dress.close in a deep ancient-giant room.

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds. 21229, 5862 and 98802 north: whole trees, no smooth green shape (storage/rented/results/probe-look-nb4-1228-1228-075758-3343818/pics/2016_*.png).

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: wood_crowns_smoke
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
