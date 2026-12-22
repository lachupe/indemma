---
id: "MAPEDIT.808"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7c31ec59c1e19444c1c4b9590577e755"
requested_at: "2026-11-15T00:37:30Z"
closed: "2026-12-12"
---

# MAPEDIT.808 — make this and room 1e and instance

## Request and captured context

```json
{
  "context": {
    "current_room": "17246",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17246"
  },
  "created_at": "2026-11-15T00:37:30Z",
  "description": "make this and room 1e and instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7c31ec59c1e19444c1c4b9590577e755",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -65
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
          186,
          -65,
          1.25849187374115
        ]
      },
      "key": "mume:1778839",
      "map_id": "17246",
      "mmapper_cell": [
        186,
        -65,
        0
      ],
      "name": "Fishing Supplies Store"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:37:35.587Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Fishing Supplies Store 17246 and the Living Quarters 17245 are one instance, entered by the way south from the Fish Market 17242.
Batch: tools/place_by_hand/hand_20261115_dwaling.json; undo: drop the space. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 17246 and the room east of it are one two-room instance joined by an arch, as asked; but a tall thin black sheet, longer than the room, stands outside the north wall beside the round green door.

Look at: room 17246, north side, MAPEDIT.808/17246-play-east.png and 17246-overview.png (left of the room)

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.808/17246-play-east.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.808/17246-side-east.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.808/17246-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.808/17246-close.png

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The store and the room 1e are one two-room instance, but a long dark sheet stands loose outside the store's north wall, beside the round green door, over the wall's whole length.

Look at: room 17246, north side (left in 17246-close.png and 17246-play-east.png)

Pictures:
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.808/17246-play-east.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.808/17246-side-east.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.808/17246-overview.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.808/17246-close.png

Capture rooms: 17246

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261115_dwaling.json; BUT stage_note: verification 2026-11-16: failed, see the record
- the branch field was: mapedit/batch-1115@17695259f

## Retake 2026-12-11

The verifier could not answer from the pictures (tools/verify_tickets.py apply): one orbit view shows a walled two-part stone-floored building, door between the halves, no roof; cannot tell whether it is an instance or whether room 1e is in the same space
Missing view: room 17246 and the room east/1e, overview from outside showing the building shell, plus an eye-height view at the entrance

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (one orbit view shows a walled two-part stone-floored building, door between the halves, no roof; cannot tell whether it is an instance or whether room 1e is in the same space)
