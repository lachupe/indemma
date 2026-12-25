---
id: "FIX.1608"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "d7b61a05b2c8 2026-12-24"
implementers: ["House kit"]
review: {"reviewer": "agent a669954669be1d1bd", "day": "2026-12-24", "sha": "b0bf5cc589", "verdict": "land", "check": ["test_gate_of_its_wall.py"], "remaining": "119734 south: FEAT.745; slabs and slit: FIX.1669", "source": "storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md", "landed": "d7b61a05b2c8 2026-12-24", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

tests/test_gate_of_its_wall.py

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

## Built 2026-12-23 (not closed, not for landing yet)

Branch fix/1608-arch-per-face-1223@d7b61a05b2 on 3632ca663f (rebase if that commit changes). Study and comparison: <storage>/topics/bake-house-workers/1608-study.md. NEEDS A DECISION (House kit): besides the eight ways with a wider own gate (119734 keeps its arch), three Catacombs halves change by the same rule: 17518:south, 95211:south, 95287:north, cave arch -> look/earth/gate, opening 2.7x3.4 -> 2.7x3.41. Steps, by reading (bake.needs on this world names nearly all): 3 (kit_face, side_portals changed), then what reads the edge and side pieces: 3y, 5 (gem_fronts in coarse_bodies), 6e (gem_fronts in answered_sides), 6c, 7, 7s, and what follows 7s. Change: side_pieces.bin 11 keys, face_walls near depth on 4 ways; way rows equal. Smokes that cover this, not run: side_kit_lining, doorway_openings, way_openings, way_object, way_object_rows, catacomb_entrance, structure_dial. Python: gate_of_its_wall, gem_fronts and neighbours OK; test_edges_kits 5 errors are kit_face.available (House kit's). This worktree lacked the meshy-fornost-gate and meshy-havens-gate models; copied from another worktree for the run, removed after. No Godot, no bake.

## Branch tip

fix/1608-arch-per-face-1223@19f12f18ae (adds only the Mirror-checked line)

## Note 2026-12-23

Fresh independent review (Sonnet, high effort) of 75ba9703bb: LAND, nothing to mend first; 75,426 records annotated without error, 13 gain a half of their own, no passage narrower, no rock half changed. Its small points are mended on 1c2c795b7a: the fact row said more than holds, and the order of asking has a test. House kit decided 2026-12-23 22:50 to keep 17518 south, 95211 south and 95287 north. Remaining, not in this change: 119734 south, 4598 north and 11492 east keep the cave arch until their kits have a wide gate (FEAT.745). Not run: Godot, the named smokes, bake, pictures.

## Independent review 2026-12-24 · b0bf5cc589 · agent a669954669be1d1bd

- reviewer: agent a669954669be1d1bd
- day: 2026-12-24
- sha: b0bf5cc589
- verdict: land
- check: test_gate_of_its_wall.py
- remaining: 119734 south: FEAT.745; slabs and slit: FIX.1669
- source: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Closing review 2026-12-25

Held (records only). The code is whole: test_gate_of_its_wall.py 14 pass. Missing: the moved part. FEAT.745 never named 119734 south, a narrow arched leaf in a wide open gap with sky each side; FEAT.745 now names it (note of 2026-12-25). Cheapest proof: a picture of 119734 south after the fix. Template acceptance still to fill.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
