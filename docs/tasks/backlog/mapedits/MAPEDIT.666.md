---
id: "MAPEDIT.666"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a0ab009e8d833708bb09d167910885e"
requested_at: "2026-11-13T20:57:14Z"
closed: "2026-12-12"
---

# MAPEDIT.666 — move this room 0.5 rooms south and draw this "fake trail" to its western connection

## Request and captured context

```json
{
  "context": {
    "current_room": "4920",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4920"
  },
  "created_at": "2026-11-13T20:57:14Z",
  "description": "move this room 0.5 rooms south and draw this \"fake trail\" to its western connection",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2a0ab009e8d833708bb09d167910885e",
  "rooms": [
    {
      "authored": {
        "centre": [
          237.0,
          -65.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          237.0,
          -65.0,
          2.09324049949646
        ]
      },
      "key": "mume:14441248",
      "map_id": "4920",
      "mmapper_cell": [
        237,
        -65,
        0
      ],
      "name": "A Trail along the Hills"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Partly fixed (move); the trail put back. A Trail along the Hills 4920 half a cell south, its middle at 237,-65.5, drawn two cells deep (237,-66.5 to -64.5) so its north way still meets In among the Hills 4918 and its south way the path 3475 in the north half of 237,-67 (MAPEDIT.665), with no gap where 3475 stood. Left open: the trail drawn along its west way to A Lost Trail 4921, three cells west (the rooms do not meet): code, filed as FIX.500. Spec tools/place_by_hand/hand_20261114_midgewater_bridge.json, applied. Undo: drop the 4920 line from the spec and apply again. Visual acceptance: pending (no captures taken; heights show after the next bake).

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): move done on main (hand_20261114_midgewater_bridge.json); the fake trail to the west link is code (FIX.500). Not staged.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): move and trail on main: the half-room move is in hand_20261114_midgewater_bridge.json and the fake trail from 4920 west to 4921 was fixed by FIX.500 (done), per the coordinator; no new edit.
Capture rooms: 4920 4921

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_midgewater_bridge.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
