---
id: "MAPEDIT.708"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "348df101bdb52d1899950c00ef0b1ef2"
requested_at: "2026-11-13T21:51:54Z"
closed: "2026-12-11"
---

# MAPEDIT.708 — this whole place is a ruined castle or fort, not some buildings

## Request and captured context

```json
{
  "context": {
    "current_room": "5583",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5583"
  },
  "created_at": "2026-11-13T21:51:54Z",
  "description": "this whole place is a ruined castle or fort, not some buildings",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "348df101bdb52d1899950c00ef0b1ef2",
  "rooms": [
    {
      "authored": {
        "centre": [
          321.0,
          -67.0
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          321.0,
          -67.0,
          0.0
        ]
      },
      "key": "mume:8348300",
      "map_id": "5583",
      "mmapper_cell": [
        321,
        -67,
        0
      ],
      "name": "Centre of the Old Courtyard"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Open: "a ruined castle or fort, not some buildings": the instance's rooms (courtyard, fallen towers, barracks rubble) are drawn from the rule's buildings; the fort look is the row `building:numenorean-fort-ruined` (raised to P2, this ticket added) with the ruined wall run and gate arch; nothing to place by hand until they exist. Visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
