---
id: "MAPEDIT.1119"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "97d97b452f14a6eac7a10a0b2ffa7655"
requested_at: "2026-11-20T00:21:14Z"
landed: "9267537524ce 2026-12-02"
stage: "user"
branch: "mapedit/1119-move-8469"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
---

# MAPEDIT.1119 — move this room 1 more south and the eastern room next to it ON THIS SIDE

## Request and captured context

```json
{
  "context": {
    "current_room": "8470",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8470"
  },
  "created_at": "2026-11-20T00:21:14Z",
  "description": "move this room 1 more south and the eastern room next to it ON THIS SIDE",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "97d97b452f14a6eac7a10a0b2ffa7655",
  "rooms": [
    {
      "authored": {
        "centre": [
          456,
          -52
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          456,
          -52,
          19.4021739959717
        ]
      },
      "key": "mume:12902546",
      "map_id": "8470",
      "mmapper_cell": [
        454,
        -53,
        0
      ],
      "name": "A Sparkling Spring"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:21:31.871Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'ON THIS SIDE' for the eastern room is unclear and its cell (457,-53) is taken by the Bottom of the Waterfall; needs the user. Not staged.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> NOPE. FABLE THIS PROBLEM. The room 8469 is STILL ONE THE NORTHERN SIDE. Literally MOVE IT one WEST OF 8467. I don't get what is so complicated. FABLE THIS

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer 2026-12-02

The user, on "the move is tied to river RV.1 and a waterfall": "It is not. The river has to flow north of it. This room
actually blocked the river with its mass. The waterfall is also down there and stays where it is. Just move it!"

## Outcome 2026-12-02 (branch mapedit/1119-move-8469)

tools/place_by_hand/mapedit74_waterfall.json (the spec that owns both lines): Above a Waterfall 8469 from 457,-52 (north of
8467) to 456,-53, one west of Bottom of the Waterfall 8467 on its row; A Sparkling Spring 8470 from 456,-52 to 455,-53, so it
stays exactly one west of 8469 (the user 2026-10-19) and is "1 more south" (this request, made at 8470). The old cell north
of 8467 is left to the river. River RV.1 and the waterfall readings are not touched (the user: "stays where it is").
`place_by_hand.py check`: the same 10 pre-existing instance-front notes as before the move, none new.
Second pass the same day (the user: "Check if any other rooms of this same path (west, room below, west south etc) ... all are on
the southern part of the river ... the river ... still flows from west to east with no issues or closures and ... a waterfall in
the close vicinity of the moved room"):
- Every room of the path stands wholly south of RV.1: 8470 (455,-53), 8469 (456,-53), 8466, 8464 and the trail below (8274 and
  8275-8280); 8471 and 8468 are instances, their ways in on 8470's south side and inside 8469. 8467 holds the pool the river
  falls into (by design). Before this pass the course cut 0.3 of a cell into Perilous Path 8466 and its bank touched 8464 and
  8470: rivers_hand.json RV.1 now keeps y -52.25 past the pool (its bank on the line between the rows) and -52.25 north of 8470.
- RV.1 runs west to east (every point east of the one before), from the lake 8487's outflow to where it sinks at 461.5. Main's
  bake stops its water at about x 456.7, where 8469 stood in its way: to see after the package bake (data/world/water.json, the
  RV.1 pieces reach 461.5).
- The waterfall: readings.json now has the fall across 8469's east side into 8467 (top east, foot west) and Under the Waterfall's
  hidden way down moved with 8469 (456.4,-53.0, behind the fall). tests/waterfalls_smoke.gd --census on this branch: "fall 8469
  (Above a Waterfall) -> 8467: drop 14.16".
Look at after the bake: the fall between 8469 and 8467, and the river unbroken north of 8470-8464.