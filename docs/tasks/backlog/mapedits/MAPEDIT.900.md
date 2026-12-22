---
id: "MAPEDIT.900"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d6eb3998157d04cfd001e058f3180efe"
requested_at: "2026-11-16T21:32:23Z"
closed: "2026-12-12"
---

# MAPEDIT.900 — no walls south, west, north and east. Fucked up

## Request and captured context

```json
{
  "context": {
    "current_room": "13234",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13234"
  },
  "created_at": "2026-11-16T21:32:23Z",
  "description": "no walls south, west, north and east. Fucked up",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d6eb3998157d04cfd001e058f3180efe",
  "rooms": [
    {
      "authored": {
        "centre": [
          341.25,
          -185
        ],
        "frame": "space:dunlending-hut",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          341,
          -185,
          0
        ]
      },
      "key": "mume:16750546",
      "map_id": "13234",
      "mmapper_cell": [
        342,
        -185,
        0
      ],
      "name": "Storage Hut"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:32:40.835Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Cause: the hut rooms 13234 and 13235 are half cells (MAPEDIT.551); EdgeTable.building_models() listed them under the Dunland round house, so the side bake laid no walls, while MapBuildings.lidless() drew no house over them. building_models() now skips a lidless room, so they keep their walls (src/shared/rooms/edge_table.gd). General code change. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> INNER walls are still missing. Actually outer walls of the building are missing as well. We can make it an instance, but I want the bug to get fixed.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: 13234 is walled on all sides from inside, arch south (o900; the hut walls since 7793f3940, shown from inside only). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-875 gone (2026-12-01); back to the open pool.

## Picture check 2026-12-11

Room 13234, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b4/MAPEDIT.900/13234-play-south.png (one orbit view, laptop).

Verdict: pass. Walls now stand on north (arched door), west, east and a low south wall around the cobbled floor.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: pass (Walls now stand on north (arched door), west, east and a low south wall around the cobbled floor.)
