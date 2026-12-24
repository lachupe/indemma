---
id: "FIX.1649"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.1649 — Tharbad's old zigzag wall in 28 hand-placed pieces and three gems still wear the old module and its smeared stone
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

## Note 2026-12-24

From the review of feat/tharbad-finish-1224 @ 7424d69905 (FEAT.633). The ring is now cut stone (city-wall-a/b, inner-face-a/b, gate-tower, corner-tower, low walls: assets/house_parts/tharbad, finish city_masonry through HouseScans.piece_material), but the old zigzag wall is still drawn in the old Town_Wall_Stone_Module: 28 hand-placed pieces, 12 on mume:13922832 and 16 on mume:2997092 (data/overlays/layout_hand.json), and three gems through the curtain_spec 'grey-castle' kit (bake/inputs/curtain_spec.py, data/props/wall_kits.json): the-old-castle-of-the-lone-lands, tharbad and minhiriath-castle, Tharbad's own outside view among them. Cure: give the hand pieces and the grey-castle kit the new parts, or take the old wall away where the ring now stands. First GemStand (src/runtime/world/gem_stand.gd) and the placed props must learn HouseScans.piece_material: today they take the model's own picture, so a part with no picture draws plain there. Needs a bake and before/after pictures of the three gems; the western entrance (11598, 11599, 11262, 11591) stays as it is.

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 11598, 11599, 11262, 11591
