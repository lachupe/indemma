---
id: "FIX.1608"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1608 — Eight gates between two separately built areas still wear the cave arch: each side needs its own arch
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

## Request and facts 2026-12-23

Asked for by the session House kit (2026-12-23 20:50, its decision, not the user's word): the ways split between two frames get a ticket of their own, with the size. Rest of FIX.1566, whose rule is: a gate in a built wall comes from its wall's own kit; no cave arch in a dwarven wall. Gates: dwarven 13756 south, 37392 north, 37470 east, 37927 north, 38035 east, 38070 south; mannish 9204 east; Numenorean 119734 south (its kit has no wide gate yet, FEAT.745). Cause (READ at 45bb7ffbd1): one arch is chosen per edge (bake/edges/kit_face.py doorway(), stored by stand()); from_its_wall() asks one wall, wall_kits.standing_face(); where the way is split, side_portals.one_face() carries that one doorway into both halves, so the built side wears the rock's arch. Proposal, not built: stand() also writes doorway_a / doorway_b where from_its_wall() over that face alone gives another gate, and one_face() takes its own. Size: about 50 lines, 30 of them tests, plus the new field in the edge record, its step row and fact; it needs a bake. To trace first: whether the game reads the pair's doorway for these ways (bake/side_pieces/side_pieces.py reads doorway.opening only for presence; the game side was not read). Done when: each side of the eight ways wears the gate of its own wall, the passage is no narrower, nothing stays open round the frame. Base: after FIX.1566.

## Note 2026-12-23

2026-12-23, fixer of FIX.1566 (House kit's decision, not the user's words): ninth way 38055:north|38120:south. It is laid apart because the two rooms share no line (long_lone, both in the Moria frame); face 38055 is a dwarven wall, face 38120 rock. One arch serves both halves, so the dwarven gate would stand in the rock wall: FIX.1566 leaves the cave arch there, on both halves, until each face has its own arch. The other eight have the rock face standing; this one has the built face standing.
