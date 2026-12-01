---
id: "MAPEDIT.1068"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a40367e985a9190d9304e902dec2a39b"
requested_at: "2026-11-19T01:01:26Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_mirkwood_east.json; BUT stage_note: acceptance 2026-11-20: broken, see the rec"
---

# MAPEDIT.1068 — east too. Possibly the best way is to either makle a 2x2 miniature of instance starting with this ex

## Request and captured context

```json
{
  "context": {
    "current_room": "107213",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107213"
  },
  "created_at": "2026-11-19T01:01:26Z",
  "description": "east too. Possibly the best way is to either makle a 2x2 miniature of instance starting with this exact room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a40367e985a9190d9304e902dec2a39b",
  "rooms": [
    {
      "authored": {
        "centre": [
          561,
          -84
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
          561,
          -84,
          1.39011549949646
        ]
      },
      "key": "mume:5119876",
      "map_id": "107213",
      "mmapper_cell": [
        561,
        -88,
        0
      ],
      "name": "Hidden Courtyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:01:31.826Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Done with MAPEDIT.1067: the courtyard's east door (into Crude Kitchen 107214) is the instance's second way in (a hut icon), and Gloomy Forest 107224's way down (the escape passage) is a third. Read: the first of the user's two options; the courtyard stays a forest room and no 2x2 miniature is made. Spec mapedit_1119_mirkwood_east.json. Undo: drop the escape-passage line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> This needs the L form house icon placed in NE corner

Capture rooms: 107213, 1068
