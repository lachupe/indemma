---
id: "MAPEDIT.1109"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b5c8cf697204b14ee3ff5556e1a8713"
requested_at: "2026-11-20T00:08:50Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1109 — the southern room may be leveled and instead presented in an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "116754",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116754"
  },
  "created_at": "2026-11-20T00:08:50Z",
  "description": "the southern room may be leveled and instead presented in an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b5c8cf697204b14ee3ff5556e1a8713",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -27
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
          217,
          -27,
          2.50339674949646
        ]
      },
      "key": "mume:3375233",
      "map_id": "116754",
      "mmapper_cell": [
        217,
        -27,
        0
      ],
      "name": "Isolated Rocky Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:09:08.681Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'leveled and presented in an instance' is unclear (the room is a one-room hill with one way); needs the user. Not staged.
