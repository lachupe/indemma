---
id: "MAPEDIT.226"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6eacf9e509097bede9d31feea68a25f5"
requested_at: "2026-10-31T14:28:26Z"
closed: "2026-11-27"
---

# MAPEDIT.226 — this room should be an instance with "drawing on the wall" type of entrance.

## Request and captured context

```json
{
  "context": {
    "current_room": "113725",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113725"
  },
  "created_at": "2026-10-31T14:28:26Z",
  "description": "this room should be an instance with \"drawing on the wall\" type of entrance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6eacf9e509097bede9d31feea68a25f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          81.0,
          -70.0
        ],
        "frame": "space:natural-chimney",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          83.0,
          -70.0,
          2.86345100402832
        ]
      },
      "key": "mume:2414803",
      "map_id": "113725",
      "mmapper_cell": [
        81,
        -70,
        -1
      ],
      "name": "Natural Chimney"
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

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/tower_hills_chimney.json. The chimney 113725 an instance, its way in drawn on Rocky Deadend 113001's rock face (door_looks west inlay). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Still broken a bit, the entrance is broken, room is an instance

## Round 2 2026-11-15 (worker me1115a): no placement change; the chimney 113725 is an instance as asked (space:natural-chimney); what is broken is its entrance piece (entrance worker's scope). Left in fixing.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): tools/place_by_hand/tower_hills_chimney.json: the Natural Chimney's way in (portal of 113001 west) moved inside Rocky Deadend 113001 against its west side, (83.125,-70), a quarter cell by half, where the drawing on the rock (door_looks inlay) is, off the Small Shelf 113726 (it straddled the shelf's east edge at 82.97). If the entrance piece itself still looks wrong, that is the entrance code (FEAT.224). Undo: drop the portal's at/size and evidence and apply again. Visual acceptance: pending.
