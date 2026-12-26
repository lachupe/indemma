---
id: "FIX.1891"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1891 — Built rooms are hollowed as rock caves: the Ranger's Home 112597, and indoor rooms whose name says Passage (120746, 11674, 11675, 37787)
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

## Found 2026-12-26

Found by the pictures of FIX.1887 (<storage>/topics/six-lids-1226/ sheet-a.png, sheet-c.png, main @ b39b2e307a). Capture rooms: 112597 120746 11674 11675 37787. 112597 Ranger's Home in a Large Tree is drawn inside as a brown rock cave, against the user's words in MAPEDIT.262 ('this is rangers home IN A TREE, not a cave') and its hand row in data/overlays/readings.json (building: true, walls timber, floor planks). It is the only one of 3,710 shell rooms that a person calls a building. 120746 Dusty Passage is a 'hall built of rough-cut stone' in a temple, walls rough_stone (stated), and is a rock hollow between two built rooms; its form is natural because masonry_rule.INDOOR_CAVE (data/vocab/room_words.json) counts 'passages?' as a cave word and the room wears no kit. 11674, 11675, 37787: the same shape (INDOORS, masonry worked, not hewn, finish natural), not looked at yet. Owner: room.masonry, tools/found_gd/rooms/masonry_rule.gd drawer(). Needs a found refresh (one designated writer) and a bake. When such a room becomes its builder's, FIX.1887's rule gives it its roof again by itself.
