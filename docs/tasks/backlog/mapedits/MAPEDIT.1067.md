---
id: "MAPEDIT.1067"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0ae00485d365b354580ed0f33c512a3b"
requested_at: "2026-11-19T01:00:40Z"
closed: "2026-11-20"
---

# MAPEDIT.1067 — norther in entrance into instance, not just hallway N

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
  "created_at": "2026-11-19T01:00:40Z",
  "description": "norther in entrance into instance, not just hallway N",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0ae00485d365b354580ed0f33c512a3b",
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
    "received_at": "2026-11-19T01:00:45.529Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The orcs' rooms off the Hidden Courtyard (the rule's cave space:escape-passage, 10 rooms: Dirty Guardroom 107217, Barracks 107216, Crude Kitchen 107214, the Rough Tunnel down to the Escape Passage) are an instance drawn as a crude hut. Its main way is north from the courtyard 107213 (the guardroom's door). Spec hand_20261119_mirkwood_east.json. Undo: drop the escape-passage line. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> This needs the L form house icon placed in NE corner
