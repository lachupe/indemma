---
id: "MAPEDIT.393"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "afeb7f8db3c00bee4b2e5c6914ca0e9e"
requested_at: "2026-11-07T01:01:10Z"
closed: "2026-11-20"
---

# MAPEDIT.393 — this instance fits the worls well

## Request and captured context

```json
{
  "context": {
    "current_room": "12023",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12023"
  },
  "created_at": "2026-11-07T01:01:10Z",
  "description": "this instance fits the worls well",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "afeb7f8db3c00bee4b2e5c6914ca0e9e",
  "rooms": [
    {
      "authored": {
        "centre": [
          240,
          -154
        ],
        "frame": "space:deep-in-the-thorns",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:deep-in-the-thorns",
        "position": [
          240,
          -154,
          0
        ]
      },
      "key": "mume:3685291",
      "map_id": "12023",
      "mmapper_cell": [
        240,
        -154,
        0
      ],
      "name": "Dense Brush"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:01:15.630Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): no change: the instance already fits (Deep in the Thorns). Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Just not done, still an instance

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds since the acceptance, no edit: space:deep-in-the-thorns (Dense Brush 12023) is turned down by hand (state rejected, tools/place_by_hand/hand_20261115_trivial.json, written after the 2026-11-15 acceptance); its rooms stand in the world. Undo: drop the state field of that entry. Visual acceptance: pending.
