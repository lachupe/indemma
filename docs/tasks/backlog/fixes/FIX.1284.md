---
id: "FIX.1284"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Props and dressing keep secret doorway ways clear regardless of Discovery (3029/1930)"}
topic_plan: "self"
fast_check: "Focused MapProps/Discovery clearance smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "ee0039e6177a 2026-12-20"
stage: "shots"
branch: "fix/1284-props-clear-secret-exits-1219@ee0039e6177a4fa4b6e210154e7e6b4db5408a6c"
stage_note: "Verifier \u00b7 visual \u00b7 Props and dressing keep secret doorway ways clear regardless of Discovery (3029/1930) \u00b7 capture --queue"
---

# FIX.1284 — A room's props stand where an unfound secret door's way runs, and move away once it is found (3029 north / 1930 south: a barn in the doorway)
## Goal and scope

Request: split from FIX.1199 (verification 2026-12-19, failed), the verifier's words on 3029 north with Discovery on: "a large pale slab also stands right behind the wall to the north". The user's report under FIX.1199, MAPEDIT.1385 (3029): "huge slab is back. to the north".
Found 2026-12-19 (FIX.928/1199 worker, the test machine): the slab is a prop, `Props/barn` (EA03_Village_OutBuilding_Cubby_01d_003, 4.66 x 4.2 x 3.81) of road room 1930 The East Road. With the secret 1930 south / 3029 north unfound it stands centred right behind the hidden doorway (3029-s1-close.png); found, it stands aside to the west (3029-s2-close.png; the headless probe without Discovery: x -5.66, z 5.96 of 1930's frame). Cause: MapProps.build() places props against `KnownExits.closure_on()` per side, and the dressing's ActiveArea takes its doors from `sides_known` (ShellFacts.known): both follow the player's knowledge, so an unfound secret door's way is free ground and a prop may stand in it; finding the door moves the prop (which also gives the secret away).
Outcome: where a room's props and dressing stand does not depend on what the player has found: the ways to every exit of the map, secret or not, are kept clear; only the drawing of the cover is Discovery's (ADR 0297, ADR 0327).
Depends on: none (FIX.1199 draws the cover itself).
Constraints: ADR 0297, ADR 0327, ADR 0011; one rule for props and dressing (ADR 0212).

Fact and owner: dressing.player_area -> src/shared/rooms/active_area.gd:allows; the props' side closures (MapProps.build(), KnownExits.closure_on()): look up with tools/facts.py who before work starts; a new row if none.

## Acceptance

- A rule test: for a room with an unfound secret door, its props' and dressing's places are the same with the secret found and unfound, and none stands in the door's way.
- 1930: no prop stands behind 3029's north doorway, found or not.

Capture rooms: 3029, 1930

## Validation

The rule test; pictures of 3029 north / 1930 south with `#discovery unfound` and `#discovery found`.

## Decisions and evidence

Pictures: <storage>/ticket-shots/2026-12-18-164613/FIX.1199/3029-s1-close.png, 3029-s2-close.png (test machine). Probe: tools/room_nodes_probe.gd --room=1930 --all (2026-12-19).
Filed 2026-12-19 by the FIX.928/FIX.1199 worker (Laptop stabilization round 2). Duplicate check: task_index.py find "prop secret door", "props discovery", "barn 1930": no hit.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: none
Implemented: nothing
Validation: none
Next action: refine (indemma-refine), then the rule in the one place the props and the dressing read their doors from
Blockers / unverified: whether the dressing (not only MapProps) also moves on finding; the barn as a prop on a road room is its own look question
