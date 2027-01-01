---
id: "FEAT.938"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.938 — Mountainsides and rocks show large uneven faces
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

## Request and trial, 2027-01-01

The user, 2027-01-01, after saying yes to large uneven faces in natural caves (FEAT.920): "CAN WE HAVE UNEVEN ROCKS AND MOUNTAINS?" and "Do a poc? Show me how it might look like?" The trial rewrites only height_fine.bin in a private copy of the world, read through MUME_WORLD_FINE: steep ground away from every room is laid anew as a net of squarish tilted faces, 12 to 24 units wide, rooms and the 5 units round them unchanged. No bake. The real change would belong to the fine height stage of step 5, so the steps after it run again: it goes with a planned bake, never one of its own. Not in the trial: loose boulders and the cliffs the client draws between two rooms. Scope and acceptance are written once the user has seen the pictures.

## Note 2027-01-01

1 Jan 2027 trial for the user's 'CAN WE HAVE UNEVEN ROCKS AND MOUNTAINS?' / 'Do a poc?'. Cutting the land's height map was rejected: the land is drawn too coarsely for faces on steep slopes, and raised rock covered views. What works is cut faces in the land's shading, no bake: storage/topics/uneven-poc/land/rock_faces_large.inc (30 and 11 units) and rock_faces_small.inc (18 and 7), called from land_body.gdshaderinc by steepness, not on water, roads, holds or the atlas. rock_faces_strong.inc was too strong. Pictures sent to the user: mountains-today-large-small.jpg; the larger one recommended, answer open. Not covered: outlines, loose boulders, client-drawn cliffs. Not measured: frame cost, Mobile and Compatibility, flicker while moving, steep green slopes. After the user's choice it goes to Graphics with a measured cost.

## Note 2027-01-01

1 Jan 2027, the user on the trial pictures of mountains and caves: 'The results for nigher - mountains or caves - does not feel like a working solution.' Both trials rejected: faces shaded onto the smooth mountain slopes, and the uneven and round cave variants with shading by form. Do not build or land them.

## Note 2027-01-01

1 Jan 2027, the user on real modelled rock pieces from free cliff scans, one cave room and one mountain first: 'Download. I thought we already did multiple times?' Trial starts with Poly Haven cliff scans (CC0), kept in keep/downloads/cc0-cliff-scans-2027-01-01.

## Note 2027-01-01

1 Jan 2027, in-game trial of scanned cliff rock bent onto the cave shell (no bake, nothing in the game changed). Pictures: storage topics/uneven-poc/caves4/caves-in-game.jpg (today left, trial right) and peaks/mountains-today-and-real-rock.jpg. Caves: walls and ceiling have real broken rock; 1.38M triangles in the cavern, 0.30M in the small cave; open: bare patches and smeared pieces on the small cave's ceiling, old shell shards showing through, floor still smooth and darker than the walls, blocky scan reads as masonry near doors. Mountains: 8.5-8.9M triangles each, patchy, brown on grey, snow lost. Frame cost not measured. Shown to the user, verdict open.
