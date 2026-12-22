---
id: "MAPEDIT.1370"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ade157a1ebf3e3dffce486cd88492d83"
requested_at: "2026-12-08T19:57:01Z"
closed: "2026-12-08"
---

# MAPEDIT.1370 — there is some issue with lightning of the background, remove objects in a dungeon

Superseded by [FIX.1005](../fixes/FIX.1005.md): the user calls it an important regression, not a map edit.

## Request and captured context

```json
{
  "context": {
    "current_room": "1",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1"
  },
  "created_at": "2026-12-08T19:57:01Z",
  "description": "there is some issue with lightning of the background, remove objects in a dungeon",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 36702,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 56.6,
      "looking_down_degrees": 14.3,
      "position": [
        -12.43,
        0.49,
        53.34
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "ade157a1ebf3e3dffce486cd88492d83",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -3
        ]
      },
      "key": "mume:9982930",
      "map_id": "1",
      "mmapper_cell": [
        26,
        -35,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T19:57:08.765Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the viewed room, looking north-east at heading 56.6° (between north and east), tilted down 14.3°, with a 40° field of view. It is roughly at ground level, about 0.5 units high. The viewed room is Kizdin Crafts (map id 1). The player's figure stands on the tiled floor near the bottom centre of the picture, so the player is probably in this room, but the capture does not confirm it.

**What is drawn:**
- **Ground:** A large square of brown stone tiles in the middle, lit by warm torchlight. Beyond it is a grey-tiled area toward the far right. The lower-left foreground is a plain dark brown surface with a bright, round light pool that does not match the tiles.
- **Walls:** Pale sandstone walls on the left, with small dark windows. The right side has a tall sandstone wall with carved blocks and a dark doorway. Far background walls are bright white with columns.
- **Props:** A tall dark pillar stands in the middle right of the floor. A stack of dark rounded objects sits near the lower right edge of the floor. A ramp or stair with a dark arch is at the left-centre. Wall torches with orange flames are mounted on the left and far walls.
- **Lines:** White dashed lines run across the floor and along the lower right edge, probably room or exit markers.

**What looks wrong against the request:** The request says the lighting of the background is wrong and asks for objects in a dungeon to be removed.
- The lighting is uneven. Background walls are bright white while the foreground is nearly black, and the lower-left light pool sits on ground with no tiles. This is the lighting fault.
- The dark pillar in the middle right, the dark rounded stack near the lower right edge, and the dark ramp or arch at left-centre look like the objects to remove (guess).

**Also seen:** Dashed lines float across the floor and the ground at the bottom-right edge. The lower-left light pool looks like a detached surface.

**Likely target:** Kizdin Crafts (id 1), the viewed room. I am fairly confident, because it is the only captured room and the picture is centred on its floor. I am unsure which object is meant for removal.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1370.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
