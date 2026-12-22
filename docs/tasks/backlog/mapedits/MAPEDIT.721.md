---
id: "MAPEDIT.721"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "735b548aa20abd8c81a2b5a6271631b5"
requested_at: "2026-11-14T15:33:56Z"
closed: "2026-11-27"
---

# MAPEDIT.721 — this whole western raising mountain (this room, SW of northern room, NW in southern room) is a mista

## Request and captured context

```json
{
  "context": {
    "current_room": "4296",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4296"
  },
  "created_at": "2026-11-14T15:33:56Z",
  "description": "this whole western raising mountain (this room, SW of northern room, NW in southern room) is a mistake, it should be already the edge of the marsh",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "735b548aa20abd8c81a2b5a6271631b5",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -67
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
          229,
          -67,
          0.0743043497204781
        ]
      },
      "key": "mume:1162169",
      "map_id": "4296",
      "mmapper_cell": [
        229,
        -67,
        0
      ],
      "name": "Wet Grasslands"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:34:02.744Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code (height stage), not hand data. West of Wet Grasslands 4296 (229,-67) the marsh rooms ramp up steadily: 4297 Edge of Marsh 0.91, 4298 1.48, 4299 2.0, 4300 2.7, 4301 3.4 (and the row south, 4302-4306, 3.4 to 1.4), against 0.3 for 4296 and -0.3 for the marsh to the north. All are terrain SHALLOW, landform marsh, drawn S slopes: the relief prior's slope from the hills at the west (117838 at 3.4) runs on through the marsh and 4296's reading "relief.slope west gentle" feeds it. The user's words: it must already be the marsh's edge, flat. Suggested fix: a marsh (SHALLOW + landform marsh) floor clamps to its neighbours' water level instead of following the relief slope, so the rise begins at the first non-marsh room; as a stop-gap a `level` height statement over 4296-4301 and 4302-4307 would do, but it is a rule, so it was not hacked in by hand. Same stage as MAPEDIT.720/722. Left open.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Cause (heights.json of main 6ff034652): the two northern marsh rows west of Wet Grasslands 4296 ramp up westward, 4297 0.9, 4298 1.5, 4299 2.0, 4300 2.7, 4301 3.4 (and 4302-4306 alike) to the Wet Trail 117838/117839 at 3.4, while the marsh south of them (4354, 4353, 99862 ...) is flat at 0.8 and the trail north (4293-4295) at -1.1: the relief prior's slope from the land west of the Midgewater runs on through the SHALLOW rooms. The words say the opposite (4296: the ground "seems to gently slope down toward the marsh"; 4297: "To the east, the land rises slightly"). Fix (hand, branch fix/ground-bumps): HS.703 share (4354 with 4297-4306: one marsh level), HS.704/705 (Wet Trail 117838/117839 at most 0.5 over the marsh edge 4301/4302), HS.706 (4296 at least 0.3 over 4297). One place, no marsh rule. Shows after the landing bake (solve). Undo: drop HS.703-706. Status: at the gate, hand-over to the coordinator (not done).
