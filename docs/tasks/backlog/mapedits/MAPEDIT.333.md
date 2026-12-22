---
id: "MAPEDIT.333"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b2d273f51b5d05a86aa4e3ff62dad5d"
requested_at: "2026-11-06T23:58:47Z"
closed: "2026-11-15"
---

# MAPEDIT.333 — the same to the east. The hut, entrance to the instance to the east also sits way too far to the eas

## Request and captured context

```json
{
  "context": {
    "current_room": "554",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "554"
  },
  "created_at": "2026-11-06T23:58:47Z",
  "description": "the same to the east. The hut, entrance to the instance to the east also sits way too far to the east.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3b2d273f51b5d05a86aa4e3ff62dad5d",
  "rooms": [
    {
      "authored": {
        "centre": [
          39,
          -53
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
          39,
          -53,
          7.09578800201416
        ]
      },
      "key": "mume:6447809",
      "map_id": "554",
      "mmapper_cell": [
        39,
        -53,
        0
      ],
      "name": "Grove of Rowans"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-06T23:58:52.816Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec hand_20261031_west_lhun.json: the tree hut's portal at 39.3,-53 (554's east edge), 0.5 wide. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

## Related

Sent through the share Worker (FEAT.125). Grove of Rowans 554 as a tree one climbs into, the instance way in: FEAT.170.

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: done

The user's words (tools/accept.py, acc0208b.json):

> duplicate
