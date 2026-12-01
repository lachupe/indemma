---
id: "MAPEDIT.1154"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dc5172a41962cddabb59ce0c442a1e9c"
requested_at: "2026-11-22T13:09:59Z"
stage: "shots"
branch: "mapedit/simple-1127@a2a945f06"
stage_note: "landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1154 — remove the building added here, i mean the little cottages.

## Request and captured context

```json
{
  "context": {
    "current_room": "115499",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115499"
  },
  "created_at": "2026-11-22T13:09:59Z",
  "description": "remove the building added here, i mean the little cottages.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dc5172a41962cddabb59ce0c442a1e9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          513,
          -167
        ],
        "frame": "space:trail-in-the-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:trail-in-the-camp",
        "position": [
          513,
          -167,
          0
        ]
      },
      "key": "mume:15909493",
      "map_id": "115499",
      "mmapper_cell": [
        513,
        -167,
        0
      ],
      "name": "Muddy Path in the Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-22T13:10:04.699Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: D. Objects that contradict the room text (route: map-edit batch, camp at 115499)
Note: remove the small cottages

Outcome 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): the frontage houses (the five little cottages) at Muddy Path in the Camp 115499 are taken out (kind house suppressed); the capture after shows the large building north and the path unchanged. Undo: drop the line. Visual acceptance: pending.
