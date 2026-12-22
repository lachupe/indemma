---
id: "MAPEDIT.902"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ebcdf459cd92285e3a15518537109a5"
requested_at: "2026-11-16T21:35:20Z"
closed: "2026-11-20"
---

# MAPEDIT.902 — no exits north and east actually. Not sure how to solve east better, dock is supposed to have contac

## Request and captured context

```json
{
  "context": {
    "current_room": "13144",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13144"
  },
  "created_at": "2026-11-16T21:35:20Z",
  "description": "no exits north and east actually. Not sure how to solve east better, dock is supposed to have contact with the water, but at least no exit north!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ebcdf459cd92285e3a15518537109a5",
  "rooms": [
    {
      "authored": {
        "centre": [
          329,
          -169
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
          329,
          -169,
          1.06487774848938
        ]
      },
      "key": "mume:5846298",
      "map_id": "13144",
      "mmapper_cell": [
        329,
        -169,
        0
      ],
      "name": "A Disused Dock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:35:25.985Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Hand side lines (data/overlays/sides_hand.json): 13144 north a fence (closed, no way), 13144 east reeds along the jetty edge toward the dry riverbed, not an opening. The east reeds also set 13145's west side. Undo: delete the two lines mapedit902-disused-dock-north/east. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> ERM Red flag. The green crap on the ground to the north - still there! Exit not blocked! REAL RED FLAG!

Outcome 2 (2026-11-17, fix/green-banks-546, FIX.546): the north fence line was never read by the fine side pass (bake/side_compose.py read no hand line), and a 0.94 drop between the dock and Rough Fields laid a bank there. Hand lines now decide the fine pass; 13144 north composes as a fence (by hand, no stretches). Not seen on a picture (no preview bakes). The east reeds line has no closed fine edge to lay on (13144 east is not composed as a closed side): left open, check after the bake.
