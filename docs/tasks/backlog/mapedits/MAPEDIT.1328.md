---
id: "MAPEDIT.1328"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1350e92dc247f7bfcd577faf2e63c8b8"
requested_at: "2026-12-01T20:35:47Z"
---

# MAPEDIT.1328 — this is top of a burial mound, lets place the room like 1west of this on, some 1U 1W of the lower to

## Request and captured context

```json
{
  "context": {
    "current_room": "3980",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3980"
  },
  "created_at": "2026-12-01T20:35:47Z",
  "description": "this is top of a burial mound, lets place the room like 1west of this on, some 1U 1W of the lower toom",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 101152,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 326.5,
      "looking_down_degrees": 21.1,
      "position": [
        2851.43,
        15.83,
        -381.4
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "1350e92dc247f7bfcd577faf2e63c8b8",
  "rooms": [
    {
      "authored": {
        "centre": [
          203,
          -10
        ],
        "frame": "space:a-space-in-fornost-1",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:a-space-in-fornost-1",
        "position": [
          203,
          -10,
          1
        ]
      },
      "key": "mume:203061",
      "map_id": "3980",
      "mmapper_cell": [
        203,
        -9,
        0
      ],
      "name": "Top of the Burial Mound"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:35:54.048Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and looks down about 21° toward the north-west (heading 326.5°, roughly north-north-west). The viewed and current room is 3980, "Top of the Burial Mound". The player's figure stands on the raised grassy platform near the centre of the picture, marked by a cyan ring.

**What is drawn:**
- **Centre:** A flat, olive-green mound top with a raised edge. Its right side drops away into a dark recess or shadowed underside. A small yellow down-pointing arrow sits near that drop-off.
- **Behind the platform (north):** A tall dark conifer and a line of round olive bushes along the edge.
- **Left (west):** Large dark-leaved and yellow-green trees, with a pale fog-like haze between them and the platform.
- **Right (east):** A brown earthen bank with stepped, notched edges, running diagonally toward the bottom-right corner. Below it, a grey stacked-stone wall.
- **Foreground (south):** A wooden fence or gate with a lattice panel, and a grey statue-like figure in the bottom-right corner.
- **Distance (upper right):** A rocky outcrop with boulders and trees on a separate green level.

**What looks wrong against the request:** The request asks for a room placed one west of this room and "1U 1W of the lower room". No lower room is captured, so the reference point is missing from the context. The mound top shows no lower room in the picture. The dark cut-away under the platform's east edge and the brown stepped bank look like a slab or cliff face that does not match a plain mound top. Also seen: the brown bank has gaps and notches, a possible floating or misplaced piece, and the grey stone wall and fence look detached from the platform.

**Likely target:** Room 3980 (Top of the Burial Mound, map id 3980) is the room the request points at, with high confidence. The lower room the request mentions is not in the context, so I cannot name it. Guess: it is the room reached by the down arrow at the platform's edge, but that is unconfirmed.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
