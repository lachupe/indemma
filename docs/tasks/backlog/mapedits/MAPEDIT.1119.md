---
id: "MAPEDIT.1119"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "97d97b452f14a6eac7a10a0b2ffa7655"
requested_at: "2026-11-20T00:21:14Z"
stage: "gate"
branch: "mapedit/1119-move-8469"
stage_note: "moved by hand spec; needs the package bake"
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
Look at after the bake: 8467's waterfall still stands on its north side (its reading names 8469 as the top across the
south side of 8469; if the fall is gone, its top reading moves to the river cell, not to 8469).
