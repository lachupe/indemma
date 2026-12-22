---
id: "MAPEDIT.796"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9887b3c2c66843df4b947ed027caec46"
requested_at: "2026-11-15T00:00:22Z"
closed: "2026-11-18"
---

# MAPEDIT.796 — the ladder placed in this room is broken, totally. Needs fixing

## Request and captured context

```json
{
  "context": {
    "current_room": "15242",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15242"
  },
  "created_at": "2026-11-15T00:00:22Z",
  "description": "the ladder placed in this room is broken, totally. Needs fixing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9887b3c2c66843df4b947ed027caec46",
  "rooms": [
    {
      "authored": {
        "centre": [
          374,
          -147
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
          374,
          -147,
          23.1793479919434
        ]
      },
      "key": "mume:8537772",
      "map_id": "15242",
      "mmapper_cell": [
        374,
        -147,
        0
      ],
      "name": "Foothills of Caradhras"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:00:41.648Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-15, mapedit/796-ladder): the way up from 15242 to 15237 (Mountain Trail, one east) is a ledge by its words ("a
narrow trail ... right above you"), drawn from the bake's shipped course (data/world/ledges.json). Seated on the shipped land that
course is no zigzag: four treads at the foot, then a jump of 3 units onto the top of the massif step (a sheer 3.4 face on the cell
line, laid by the planes stage after the notch was cut), then the lane running down along the cliff's top. The class: the client drew
every shipped course whatever the land under it; 38 of 55 shipped courses were broken so (a headless probe, each course seated as the
client seats it, `GroundLedges.ledge_whole()`).

Fix (the class): `GroundLedges.seated()` seats a shipped course, and `GroundWays.between()` draws it only when the seated course is
whole; else a ladder up the face (`chosen_by` "notch lost"), as for a pair with no shipped course. Rule test in
tests/zigzag_ledge_smoke.gd (a course on its land whole; on that face laid sheer, not). ways_census: ledges drawn 54 -> 17, ladders
over the ground 459 -> 496 with gaps 0, the ledge shelves' inner edge over the land 6.42 -> 0.33 at most. 15242's way up is a timber
ladder (324 triangles). The bake side (the notch lost to the planes stage) is FIX.533.
Undo: revert the branch's commit. No overlay or data edit. Visual acceptance: pending (shots).

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> No ladder can be read in 15242: beside the character there is only a scatter of small flat stones with an up arrow, leading to a rock lump.

Look at: room 15242, just north-east of the middle: 15242-close.png

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.796/15242-play-north.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.796/15242-play-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.796/15242-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.796/15242-close.png

Epic: FEAT.272 (exits down and up), 2026-11-17
