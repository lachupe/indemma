---
id: "FIX.1090"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "622ea7723c0f 2026-12-12"
closed: "2026-12-16"
---

# FIX.1090 — place_people_drawn_smoke recomputed a face's kit with the GDScript mirror KitFace, which lacks wear.py's one-wear vote (5594)
## Goal and scope

place_people_drawn_smoke (map tier), red on main fc4dbcdaed and 470966baa1: `5594's west face as baked wears what its people's record gives (dwarven, by the hand): baked cut_rock, now dwarven_cut` (and its east, north, south faces). The v0.2.0 release red list (<storage>/release-train/v020-maptier-reds-1211.md).

Fact and owner: wall.wears (owner bake/room_rules/room_facts/wear.py:of, record data/world/edges.json.gz); place.people (owner bake/inputs/folk.py:build_people), whose drawn_check is this test.

## Acceptance

- The test reads the record, never recomputes a face: every baked face of the four picked rooms carries its people's record (`culture` == PlacePeople.kit_culture()); resolve()'s culture is the record's people.
- The kit a face wears stays wall.wears' (tests/test_wall_wear.py).

## Validation

place_people_drawn_smoke by name on the release bake: PASS (76 s, the run log in storage). tools/quick_gate.sh.

## Decisions and evidence

- Cause: the test called KitFace.annotate() (tools/found_gd/edges/kit_face.gd, the GDScript mirror of the edge facts). Since b11df22e21 (2026-12-09, ADR 0104, the user: "broken walls (mixed type)") wear.py:of gives every room of a building or space one wear by vote. 5594 (dwarven by the hand, hewn, natural) lies in a space whose vote is cut_rock; its own reading would be dwarven_cut. The bake's record is right (kit cut_rock, culture dwarven); the mirror has no vote.
- The mirror KitFace.room_kit() still decides a kit without the vote for the Godot bake steps that call it (bake/edges/edge_ways.gd, tools/found_gd/steps/found_tool.gd): a mirror drift for the wall.wears owner to settle (tools/edges_parity.py), not done here.
- facts.json place.people drawn_check text says what the test now checks.

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape
Implemented: tests/place_people_drawn_smoke.gd reads each baked face's culture against PlacePeople; comments dropped; docs/contracts/facts.json drawn_check text.
Validation: PASS by name on the release bake (cc14678c51's world).
Next action: none
Blockers / unverified: KitFace.gd's room_kit() without wear.of's vote (a mirror drift; edges_parity not run).

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
