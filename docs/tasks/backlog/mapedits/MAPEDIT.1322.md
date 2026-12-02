---
id: "MAPEDIT.1322"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "971eef0a15f1ffbfc7636a631d7922e6"
requested_at: "2026-12-01T20:32:07Z"
landed: "159f2e74f873 2026-12-02"
stage: "fixing"
stage_note: "acceptance 2026-12-02: broken, see the record"
---

# MAPEDIT.1322 — there is no exit north

## Request and captured context

```json
{
  "context": {
    "current_room": "116659",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116659"
  },
  "created_at": "2026-12-01T20:32:07Z",
  "description": "there is no exit north",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 212512,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.7,
      "looking_down_degrees": 39.2,
      "position": [
        3035.7,
        47.44,
        -53.44
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "971eef0a15f1ffbfc7636a631d7922e6",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -29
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
          216,
          -29,
          2.76579475402832
        ]
      },
      "key": "mume:3487149",
      "map_id": "116659",
      "mmapper_cell": [
        216,
        -29,
        0
      ],
      "name": "Reedy Plains near a Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:32:17.045Z"
  }
}
```

## What the picture shows

**View**

The camera looks roughly north (heading 1.7°) from high above and behind, tilted down about 39°. The player is the small figure with a cyan ring near the centre-bottom, standing on grass. The viewed room is most likely "Reedy Plains near a Hill" (116659), but the captured display position (216, -29) is in a different frame from the camera position, so this link is a guess.

**What is drawn**

- **Ground:** sandy tan dirt, with patches of grass in the middle and a field of yellow crops at bottom-left. Thin pale lines mark room edges across the ground. A pale line runs east-west about one room north of the player.
- **North of the player:** a tall, thin standing stone slab runs north from about the middle of the view, next to a small ruined block (the label "Fornost" sits above it). A large dark dead tree stands further north.
- **East (right):** a grey rock mound or cliff face, and a fortified stone building with an arched doorway and a round tower. Another tall stone tower stands at top-right.
- **West (left):** a boulder field and rocky slopes.
- **South (bottom):** a stacked wooden crate or plank pile at bottom-centre, a dark bush, and a cobbled patch at bottom-right.

**What looks wrong against the request**

The request says there is no exit north. The thin standing slab and the pale room-edge line lie directly north of the player's tile. The picture does not show a clear opening there, so the north side looks closed. Whether a missing exit or a wrong wall is the problem cannot be settled from the image alone.

Also seen: the tall slab looks like a free-standing wall or pillar rather than a room wall, and the two ruined blocks beside it are unclear.

**Likely target**

Room 116659 "Reedy Plains near a Hill" (the viewed and current room), moderate confidence. The north edge of this room, where the slab stands, is the most likely point of the request.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).

## Acceptance 2026-12-02: broken

The user's words (tools/accept.py, 2026-12-02-2339.json):

> Nothing change, the exit to the north still looks completelly open. Let fable TAKE this ticket and FIX this ticket.
