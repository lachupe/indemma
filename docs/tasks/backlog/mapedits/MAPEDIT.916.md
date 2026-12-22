---
id: "MAPEDIT.916"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c8195e58ed3eb769ba19370d6316e345"
requested_at: "2026-11-17T14:04:02Z"
superseded_by: "FIX.796"
closed: "2026-12-12"
---

# MAPEDIT.916 — room west and east is flickering, two grounds mix - something green and city ground

## Request and captured context

```json
{
  "context": {
    "current_room": "108329",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108329"
  },
  "created_at": "2026-11-17T14:04:02Z",
  "description": "room west and east is flickering, two grounds mix - something green and city ground",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c8195e58ed3eb769ba19370d6316e345",
  "rooms": [
    {
      "authored": {
        "centre": [
          41,
          -79
        ],
        "frame": "space:elven-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          44,
          -83,
          0
        ]
      },
      "key": "fp:295d985943de",
      "map_id": "108329",
      "mmapper_cell": [
        41,
        -79,
        0
      ],
      "name": "An Old Statue"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:04:08.195Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## 2026-11-25

Pictured with MAPEDIT.913 (same place, same finding): see MAPEDIT.913, "Pictures through the capture console". Parked.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-11 by FIX.796

The flicker in room 108329 (two grounds mix, flicker) is a case FIX.796 lists (landed 2026-12-11, one surface, one light, one water). Recheck this room in FIX.796's shots; reopen with that evidence if it still flickers. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.796.
