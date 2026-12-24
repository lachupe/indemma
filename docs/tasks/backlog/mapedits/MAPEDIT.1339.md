---
id: "MAPEDIT.1339"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "08bee3175e5aaaa7b0880fc02dea0c42"
requested_at: "2026-12-01T21:41:44Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "324ce352a4e7ae7bdd3bdbc1f09b241ed789b366ba6b9228ebc3d5f64f22caff", "cameras": ["12216|3968:23.99:2151.1:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-player.png", "<keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-side-south.png", "<keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-down.png", "<keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the round palisade village is smaller and stands south of the player in room 12216, and the player at the room's middle stands clear of it on open heath (12216-down, 12216-close and 12216-play-south have south at the top; 12216-player, camera as in the request, has north up and the ring at the bottom, about a quarter of the frame wide where the request's ring was about a third)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1339 — leaving the village from the south leaves you visually still standing in the village. I guess the vi

## Request and captured context

```json
{
  "context": {
    "current_room": "12216",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12216"
  },
  "created_at": "2026-12-01T21:41:44Z",
  "description": "leaving the village from the south leaves you visually still standing in the village. I guess the village icon is too big. scale it down a little",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 271372,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3968,
        23.99,
        2151.1
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "08bee3175e5aaaa7b0880fc02dea0c42",
  "rooms": [
    {
      "authored": {
        "centre": [
          274,
          -168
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
          274,
          -168,
          0.566830813884735
        ]
      },
      "key": "mume:10299570",
      "map_id": "12216",
      "mmapper_cell": [
        274,
        -168,
        0
      ],
      "name": "Heath-covered Land"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:41:55.048Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0, north up on the map) from high above, tilted about 46° down with a 40° field of view. The viewed room is Heath-covered Land (map id 12216), which the view centre appears to fall on. The room is a tile of open tan ground between faint grid lines, roughly the middle third of the picture.

**What is drawn:**
- **Ground:** Mostly dry tan heath with scattered green tufts and grass clumps, plus darker patches. To the west (left) is a flatter, greener grass area that looks like a different terrain tile.
- **North (upper half):** Sparse grass and a few dark shrubs. A bush sits upper right.
- **East (right):** Heath continues, with a dark bush cluster and a group of pale boulders at the lower right.
- **South (lower centre):** A circular village icon: a low ring of stacked stones or logs, about 450 px across, with wooden frames and racks inside, a small ring-shaped well or fire pit in the middle, and a reddish figure on the north rim. The ring extends below the lower grid line into the tile south of the viewed room.
- **West (left):** A grey stone pedestal or monument with a dark sphere on top, and a smaller grey marker beside it.
- **Labels:** None visible.

**What looks wrong against the request:**
- The village icon is the large ring at the bottom centre. It spans past the room's south edge, which fits the report that leaving south keeps you standing inside the village. Scaling it down (as requested) should bring its footprint inside the intended tile.
- The ring's wooden frames and the stone rim may be the parts that make it read as large; the stone pedestal to the west is a separate prop.

**Also seen:** The pale boulders at lower right and the grey pedestal at left look like separate props, not part of the village. Nothing obviously floating or missing.

**Likely target:** The village icon in the south of Heath-covered Land (12216), or its neighbour to the south. I am fairly sure about the icon, since it is the only large circular structure. I am less sure which room id it belongs to, since the request only names 12216 as the viewed room.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.795: arriving inside the village model; this ticket is the village icon's size. The request was REQ of the root-cause folder 2026-12-02.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-player.png
- <keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-side-south.png
- <keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-down.png
- <keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1339/2026-12-24-12216-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
