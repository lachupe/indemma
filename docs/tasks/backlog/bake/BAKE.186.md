---
id: "BAKE.186"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.186 — Atlas look: secondary roads break into dots, and shallow marsh is counted as open water: the baked far levels need whole roads and an open-water share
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

## Found, 2026-12-23

From FEAT.626, for a later bake. (1) Secondary map roads are drawn 1 pixel wide by bake/land/arda.py and then cut at 0.3 to 0.6 in world_terrain_body.gdshaderinc, so they show as dots when zoomed out, with the atlas on or off (shots/atlas-shots-forward_plus/road-1000-off.png and -auto.png). (2) Pass 2 of the far levels counts SHALLOW as water, so marsh and river cannot be told apart cleanly; an open-water share in its alpha (constant 1.0 today) would. Until then about half of all marsh rooms, and part of the Midgewaters, read as blue water in the atlas. Field, writer, readers and version step: storage/topics/bree-finish/1223/atlas-look.md.
