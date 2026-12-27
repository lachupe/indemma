---
id: "FIX.1981"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["MAPEDIT.1018"]
verification: {"visual": "North of 8896 only the intact village's entrance shows; the rock door east of 15279 stands"}
topic_plan: "self"
fast_check: "tests/test_edges_portals.py"
deep_check: "after the bake, pictures of 8896 and 15279"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "Open mapedit tickets"]
closed: "2026-12-27"
superseded_by: "MAPEDIT.1018"
---

# FIX.1981 — The razed village's entrance north of 8896 is drawn as a gate again, though the user asked to hide it
## Goal and scope

Request: MAPEDIT.1018, the user: "This is a dynamic changing places. Sometimes it is intact, sometimes it is razed. Never both. SO, just keep the normal one north. and the second one - just hide the entrance. Game will sort it out. We need one village to the north, thats it"
Outcome: the razed village's entrance north of 8896 draws nothing of its own; the intact village keeps its one entrance. The rock door east of 15279 (MAPEDIT.1535) stays.
Depends on: none. Side effect of b290d4af3e.
Constraints: a general rule that tells "no model, the game draws its door" from "draw nothing"; no room exception.

Fact and owner: portal_of() (bake/edges/portal_look.py), mirror tools/found_gd/edges/door_look.gd

## Acceptance

- North of 8896 only the intact village's entrance shows, with Discovery on and off.
- The rock door east of 15279 still stands in the cliff.

## Validation

Capture rooms: 8896, 15279
Fast: tests/test_edges_portals.py. Needs a bake.

## Decisions and evidence

Found by the review of 2026-12-27 (<storage>/topics/mapedits-1226/review-landed-1227.md): both ways have look none; b290d4af3e took the entrance model name off both, so the side row now draws a door at each. Picture: <storage>/ticket-shots/mapedits-1227/secret-1535.png (a closed field gate). Not checked: whether that gate is the razed door or the intact one, and the covered state.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Not a defect 2026-12-27

By data and picture there is one village and one gate north of 8896. The gate is the door of the one map exit (row 8896:north|113418:south, field_gate, HIDDEN); the razed village adds no mark (its portal has look none and no model); the intact village draws its houses at (491,-71) and has no door of its own on that side. This is what MAPEDIT.1018 and MAPEDIT.82 ask (one village, one entrance). b290d4af3e only gave the exit its gate back, where a bare gap in the fence stood. Not seen: a picture with Discovery on. No code changed.

## Superseded 2026-12-27 by MAPEDIT.1018

not a defect: one village and one gate stand north of 8896, as MAPEDIT.1018 asks; nothing changed
