---
id: "FIX.1284"
kind: "fix"
status: "done"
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
requests: ["MAPEDIT.1385"]
dropped_requests: ["FIX.1199", "FIX.928"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Request link 2026-12-22

FIX.1199 is the ticket this was split from, FIX.928 names the worker who found it (requests none. dropped FIX.1199, which held camera in room 891 at 544:1.55:157:0.5:2.2; camera in room 3029 at 2534.28:27.7:729.55:14.7:42.1; camera in room 6859 at 5347.01:16.34:99.39:354:37; camera in room 106590 at 8000:6.15:909:112.3:-0.5; camera in room 5617 at 4864:1.14:483:297.7:-7.1. dropped FIX.928, which held camera in room 6919 at 5020.93:8.18:569.91:0.4:37)

## Request link 2026-12-22

the user's report at 3029: the slab to the north was found to be this ticket's barn (requests MAPEDIT.1385)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the secret 3029 north / 1930 south unfound: every picture draws the gate in the bale wall (3029-side-north, 1930-side-south, 3029-player), the found or Discovery-off state, where the barn already stood aside before the fix. The complaint (the barn centred behind the hidden doorway) appears only with the secret unfound, so these pictures cannot tell fixed from unfixed
Missing view: room 3029 toward north and room 1930 toward south, eye height and close from above, once with '#discovery unfound' (cover drawn) and once with '#discovery found', same camera; the doorway's way behind the cover clear of the barn in both, the props in the same places
Capture plan: d42f44173b56a75789e718f7b235c2d34348afe2baa973ff68fc8e49819ce754

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
