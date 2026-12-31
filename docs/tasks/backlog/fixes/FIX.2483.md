---
id: "FIX.2483"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit New"
track: "House kit"
verification: {"visual": "After a bake the named rooms show what the acceptance lists"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_post_foot tests.test_side_kits"
deep_check: "bake and pictures of the named rooms"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "fix/bedroom-post-103763-1231"
worktree: "mume3d-hk-post"
stage_note: "pushed; no gate, review or bake yet"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-post", "branch": "fix/bedroom-post-103763-1231", "started": "2026-12-31T16:03:20Z"}
---

# FIX.2483 — A wall copied from the room across is laid twice on one line
## Goal and scope

Request: the coordinator of the House kit session, 2026-12-31: a face whose look is copied from the room across is left out "when that room is
laid in the same frame and really lays that wall. No side may end up open."
Outcome: 8003 south shows one canvas, that of the pavilion 18155, and not two in one plane.
Depends on: MAPEDIT.1834 (branch fix/walls-rivendell-1231). The two branches land together: its test of one canvas passes only with this fix,
and this fix changes no side of the world without its wall rows.

## Acceptance

- 8003 south: only 18155's canvas stands on the line, and the side is closed.
- A copied face stays wherever the other room lays no kit wall there, lays a low run, covers only part of the stretch, or its wall reaches less
  than 1.8 above this room's floor.

Capture rooms: 8003

## Validation

`python3 -m unittest tests.test_side_kits tests.test_side_frames tests.test_side_pieces`; with MAPEDIT.1834 also `tests.test_rivendell_wall_sides`.

## Decisions and evidence

All 1774 frame passes (23572 sides) laid in memory before and after, on the landed world of 2026-12-31: no side changes.

## Handoff / resume

Implemented: `bake/side_pieces/side_kits.py` lone_face() and wall_across().
Next action: review, gate together with MAPEDIT.1834, then the shared bake.
Blockers / unverified: not baked, not seen in the game. The pavilion's floor is lower, so about 2 of the canvas's 4.15 stand over the track.
