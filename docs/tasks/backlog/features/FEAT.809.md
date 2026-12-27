---
id: "FEAT.809"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Remove the house door markers now. Keep movement rules intact. Record the larger rideable opening as a follow-up design, separate from the immediate removal. Reconcile FEAT.11."}
topic_plan: "self"
requests: ["8eb27987ec76f50be3adc5beb8f140d9"]
---

# FEAT.809 — Remove no-ride signs from house doors

## Goal and scope

Remove no-ride signs from house doors.

## Covers

### Inside the Settlement Walls (9548)

> Lets NOT put the no-ride sign in front of every house that is noride. Lets better keep the doors normal sized and for RIDEABLE doors, make them obviously bigger. For now, just remove no-rides away from infront of every house

8eb27987ec76f50be3adc5beb8f140d9 · <keep>/finds/request-pictures/8eb27987ec76f50be3adc5beb8f140d9.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "9548",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9548"
  },
  "created_at": "2026-12-27T00:29:36Z",
  "description": "Lets NOT put the no-ride sign in front of every house that is noride. Lets better keep the doors normal sized and for RIDEABLE doors, make them obviously bigger. For now, just remove no-rides away from infront of every house",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 237316,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 21.3,
      "looking_down_degrees": 1.1,
      "position": [
        7808,
        1.55,
        480
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "8eb27987ec76f50be3adc5beb8f140d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          514,
          -65
        ],
        "frame": "space:homestead-road",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:homestead-road",
        "position": [
          514,
          -65,
          0
        ]
      },
      "key": "mume:4451917",
      "map_id": "9548",
      "mmapper_cell": [
        514,
        -65,
        0
      ],
      "name": "Inside the Settlement Walls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:29:42.872Z"
  }
}
```

## Acceptance

Remove the house door markers now. Keep movement rules intact. Record the larger rideable opening as a follow-up design, separate from the immediate removal. Reconcile FEAT.11.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.
