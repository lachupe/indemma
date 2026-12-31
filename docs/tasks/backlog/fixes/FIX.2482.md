---
id: "FIX.2482"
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
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-post", "branch": "fix/bedroom-post-103763-1231", "started": "2026-12-31T16:03:13Z"}
---

# FIX.2482 — A wall post at a floor's corner hangs in the air
## Goal and scope

Request: the coordinator of the House kit session, 2026-12-31, after the world measurement: "A post reaches the ground when its room is not
underground and the drop is at most one map level (4.6)."
Outcome: a corner post that seating leaves in the air is drawn down to what lies under it, its top kept. Underground rooms, deeper drops and
storeys of no frame stay as they are.
Constraints: no rule for a single room; a post that stands on a floor, a wall top or a wall that carries it is left.

## Acceptance

- The post at the corner of 103763 north stands on the land, and so do those of 18146 west and 22046 east.
- No other visible side of the world changes. 17950 south changes too, behind the post of the room below that already stands there.
- 99002 east stays: the post of the room below already carries its foot, so it did not hang.

Capture rooms: 103763, 18146, 22046

## Validation

`python3 -m unittest tests.test_post_foot tests.test_side_kits tests.test_side_frames tests.test_side_pieces tests.test_open_world_kits`

## Decisions and evidence

All 1774 frame passes (23572 sides) laid in memory before and after, on the landed world of 2026-12-31: four sides change, one post each:
22046 east 11.5 to 9.2, 103763 north 1.95 to 0.006, 17950 south -1.737 to -3.85, 18146 west -1.502 to -4.612. The request expected five; the
fifth is 99002 east, see the acceptance.

## Handoff / resume

Implemented: `bake/side_pieces/piece_footing.py` reach_ground(), called by side_pieces.run().
Next action: review, gate, then the shared bake.
Blockers / unverified: not baked, not seen in the game. Storeys of no frame are left out by the rule and were not laid.
