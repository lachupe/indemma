---
id: "MAPEDIT.692"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "336afdabfd9a7c19836ccc8e83b078fb"
requested_at: "2026-11-13T21:28:53Z"
closed: "2026-12-12"
---

# MAPEDIT.692 — cellar misses the ground again

## Request and captured context

```json
{
  "context": {
    "current_room": "75956",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "75956"
  },
  "created_at": "2026-11-13T21:28:53Z",
  "description": "cellar misses the ground again",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "336afdabfd9a7c19836ccc8e83b078fb",
  "rooms": [
    {
      "authored": {
        "centre": [
          289.0,
          -71.0
        ],
        "frame": "space:inside-a-ruined-tower",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:inside-a-ruined-tower",
        "position": [
          289.0,
          -71.0,
          -2.0
        ]
      },
      "key": "mume:4755320",
      "map_id": "75956",
      "mmapper_cell": [
        287,
        -71,
        0
      ],
      "name": "Ruined Cellar"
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

Triage 2026-11-14 (arch): put back, not a hand edit. The Ruined Cellar 75956 is a room of the tower instance at its
right storey (-2 under the entrance); a cellar with no ground under it is the floor class of FIX.480 (instance rooms
with no floor; implemented on its branch, waiting to land and for the user's look). Re-check this room after FIX.480 lands.

## Re-check 2026-11-22 (fix/broken-ground worker, current main 52f6d13ec)

Off-screen picture (`storage/tmp/brokenground/a5/f75956.png`): the Ruined Cellar has its cobbled floor, the ladder up
and walls; FIX.480's instance floors landed. Looks fixed; waits for the user's look.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
