---
id: "MAPEDIT.1029"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "adc233d3076be173b4cb09564f50a5ab"
requested_at: "2026-11-18T23:54:51Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_beorn_lands.json; BUT stage_note: acceptance 2026-11-20: broken, see the recor"
---

# MAPEDIT.1029 — or if you manage, this one is also outside, the house is in the middle between this and room 2w

## Request and captured context

```json
{
  "context": {
    "current_room": "10341",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10341"
  },
  "created_at": "2026-11-18T23:54:51Z",
  "description": "or if you manage, this one is also outside, the house is in the middle between this and room 2w",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "adc233d3076be173b4cb09564f50a5ab",
  "rooms": [
    {
      "authored": {
        "centre": [
          491,
          -39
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
          491,
          -39,
          2.16202449798584
        ]
      },
      "key": "mume:9225450",
      "map_id": "10341",
      "mmapper_cell": [
        491,
        -39,
        0
      ],
      "name": "Backyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:54:57.139Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/mapedit_1119_beorn_lands.json: Backyard 10341 and Lead-in to a House 10343 stay in the world; the house (Inside a House 109439, Hiding Room 10344) an instance drawn as a house on the border between them (498.5,-39; the rules draw the two side by side at 498 and 499). Undo: drop the line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> The house is not even close to the middle between two rooms

Capture rooms: 10341, 1029
