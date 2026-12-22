---
id: "MAPEDIT.975"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ee61571eaa1b3132bc16dbc3222ec8aa"
requested_at: "2026-11-17T22:20:43Z"
closed: "2026-11-28"
---

# MAPEDIT.975 — also missing walls

## Request and captured context

```json
{
  "context": {
    "current_room": "14146",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14146"
  },
  "created_at": "2026-11-17T22:20:43Z",
  "description": "also missing walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ee61571eaa1b3132bc16dbc3222ec8aa",
  "rooms": [
    {
      "authored": {
        "centre": [
          309,
          -210
        ],
        "frame": "space:in-a-small-encampment",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:in-a-small-encampment",
        "position": [
          309,
          -210,
          0
        ]
      },
      "key": "mume:15698052",
      "map_id": "14146",
      "mmapper_cell": [
        309,
        -210,
        0
      ],
      "name": "Inside a Common Hut"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:20:49.057Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Related

Likely the same cause as the red flag MAPEDIT.953 (rooms drawn small behind a way-in look that no builder stands, so no walls; fix/outpost-walls-953, package m1118a). Check this room after that lands; if walls are still missing, it is a second cause.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: the encampment's hut rooms walled from inside (7793f3940). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: the encampment's hut rooms walled from inside (7793f3940); no new edit.
Capture rooms: 14146
