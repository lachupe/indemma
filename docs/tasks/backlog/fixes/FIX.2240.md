---
id: "FIX.2240"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The rooms' pictures after the next bake"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "landing gate"
landed: "1a07c4f1b23b 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Mapedit and small map fixes", "mume-7c"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["stairs_in_sight_smoke"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "1a07c4f1b23b 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2240 — Stairs 5424 east and 5426 east still end at a closed wall or a door half hidden by rock
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 5424 east, with the secret found, shows one clear stone doorway: no post in it, no boulder over it; not found, a plain wall.
- 5426 east opens where the stair climbs to 5425, seen from 5426's floor.
- The rule that cures it is counted over the whole map, before and after.

## Validation

Capture rooms: 5424 5426 5425 5400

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

## Note 2026-12-29

Seen on main 53af619a02, 2026-12-28 pictures x741a (5424 east, found), x741b (5424 from above), x742a and x742b (5426 east), run <storage>/rented/results/main-1228-213437-4040279/pics. MAPEDIT.741 (the user: "eastern stair is a secret and needs a doorleaf"): with the secret found, a pale arch top shows behind rock pieces, a boulder sits over the lintel into the ceiling; the fix b9995f74a5 is in these pictures. MAPEDIT.742 ("same thing with the stair E U"): the small stair up east from 5426 to 5425 ends at unbroken rock, no opening. Both tickets were closed as landed before these pictures. Wanted: 5424 east shows a clear stone door once found and a plain wall before; 5426 east opens where the stair climbs. MAPEDIT.1578 (the floor above the stair) waits for this.

## Note 2026-12-29

741: way_piece() in bake/side_pieces/side_kits.py lifted the gate of a doored stair to the upper floor and closed_round() walled up the space beneath it, while the flight begins at the lower floor. The gate now stands on the lower floor (branch fix/2240-stairs-1229, test in tests/test_side_kits.py). Two doored stair sides on the map: 5400|5424 and 109557|109560. Not baked or pictured yet. 742 (5426 east, a stair without a door) is still open: the kit wall leaves its gap, the client never cuts the lower room's own step face for a doorless stair (map_room_view.gd, room_faces.gd).

## Note 2026-12-29

742: a boulder and a rock crest up to 0.7 high stood at the head of the stair. Both are now kept off the head and foot of an open stair (525102de9d); pictures y742a-c in <storage>/rented/results/fix-2240-stairs-1229-1229-074607-2015404 show the floor running clear to the stair. From 5426's own floor the opening still shows the upper room's brown ceiling. Both parts are in bake/ten-mapedits-1229 @ 0443c7f06cf0d76559a28a515ced4d88ee151120, handed to the coordinator. 741 needs a picture after the bake.

## Decisions and evidence

30 Dec, Bugfixing on pictures of main (main-1230-003054-423617): 5424 east now has an open doorway, but a grey post stands in it and a boulder hangs above; 5426 east still ends at a wall of rock.

## Note 2026-12-30

Branch fix/2240-2258-stairs-patches-1230 @ 33e1fe9bfa. Second review (review-2240-round2.md) FIX FIRST on small points: tier line, mirror reasons, 109560 north (up to 109557) loses its dark today too, smoke's loose spot; all done in 33e1fe9bfa. The next bake opens the floor over the stair in 5424, 5425 and 95860. Walking there is untested. The doored twin 5424 east loses the dark but rock of 5400's cave passage still hides most of its steps: own ticket.

## Note 2026-12-30

Split off: FIX.2418 (cave rock over the steps behind 5424's east door), FIX.2419 (standing height over the new floor openings).

## Independent review 2026-12-30 · 82412f64842b · af7f5b054c3306a13

- reviewer: af7f5b054c3306a13
- model: opus
- day: 2026-12-30
- sha: 82412f64842b
- verdict: land
- check: stairs_in_sight_smoke
- source: <storage>/topics/mapfix-1230/review-2240-round2.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Note 2026-12-30

Reviewed LAND at 82412f6484. Acceptance 1 (a clear doorway at 5424 east) is only half met: the dark is gone, the cave rock over the steps is FIX.2418. Pictures of 5424 west, 5425 west and 109560 north with the next bake's stairs are queued.

## Note 2026-12-30

Pictures at the final code with the next bake's stairs moved in memory (storage/topics/mapfix-1230/shots-2240-round3): 5424 west and 5425 west show the open stair, no green land; 109560 north shows its steps when found and a whole wall when not; 5424 east as before (FIX.2418).

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: stairs_in_sight_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2027-01-01

Follow-up from review 414: no closed stair without a drawn flight is left on the map, so the 'keeps its dark' rule (src/runtime/rooms/map_room_view.gd openings_of) has no covering case. Idea: a made-up case in face_opening_smoke, a closed up-stair whose way is chosen by StairRun.PASSAGE must have a blind opening.
