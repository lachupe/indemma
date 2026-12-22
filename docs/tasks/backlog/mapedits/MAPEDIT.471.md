---
id: "MAPEDIT.471"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "63bd3c6245236cb66bb140e5b04118c8"
requested_at: "2026-11-07T17:10:47Z"
closed: "2026-12-12"
---

# MAPEDIT.471 — If not yet handled, a few issues here. Durins chimney passes the room, exit east should be a miniatu

## Request and captured context

```json
{
  "context": {
    "current_room": "12077",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12077"
  },
  "created_at": "2026-11-07T17:10:47Z",
  "description": "If not yet handled, a few issues here. Durins chimney passes the room, exit east should be a miniature on its own in the eastern room. This room is a miniature or rather squeezed in with northern room, nothing else. Issue of the northern room: it's exit north is a wall, but the wall got lowered and scaled to miniature size, so there is an opening above the wall. The door being smaller might actually be fine, but the opening above the room and the door should not exist",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "63bd3c6245236cb66bb140e5b04118c8",
  "rooms": [
    {
      "authored": {
        "centre": [
          252.0,
          -162.0
        ],
        "frame": "space:mume:10706692",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          250.0,
          -167.0,
          0.675108671188354
        ]
      },
      "key": "mume:10706692",
      "map_id": "12077",
      "mmapper_cell": [
        252,
        -162,
        0
      ],
      "name": "By the Neglected Cottage"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): By the Neglected Cottage (12077) and On an Overgrown Pathway (99313) plain rooms in the two halves of the free cell (250,-167), no miniature (the 398 miniature's window front was the lowered wall with the gap over the barn's door); the Small Cottage (12079, 12080) its own miniature in the cell east, (251,-167), entered from 12077 east. The chimney part: FIX.374. Undo: drop the lines in hand_20261107_greyflood.json. Visual acceptance: pending.

Capture rooms: 12077

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_greyflood.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
