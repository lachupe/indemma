---
id: "MAPEDIT.1717"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "34cc3d97c707dbd900a190b754ecca91"
requested_at: "2026-12-29T00:56:01Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1590"
---

# MAPEDIT.1717 — This silly building just appearing out of nowhere to the east. Makes little to no sense. Its is also

## Request and captured context

```json
{
  "context": {
    "current_room": "11526",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11526"
  },
  "created_at": "2026-12-29T00:56:01Z",
  "description": "This silly building just appearing out of nowhere to the east. Makes little to no sense. Its is also the reminder of the OLD WALL KIT.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 255092,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 49.2,
      "looking_down_degrees": 21.2,
      "position": [
        2992.67,
        24.93,
        2544.79
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "34cc3d97c707dbd900a190b754ecca91",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -191.5
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -192,
          0
        ]
      },
      "key": "mume:1395213",
      "map_id": "11526",
      "mmapper_cell": [
        216,
        -192,
        0
      ],
      "name": "A Small Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:56:08.218Z"
  }
}
```

## What the picture shows

**View:** The camera stands above and southwest of the scene, looking northeast (heading 49°) and tilted about 21° down. The player stands on the plank bridge in the centre of the view. The viewed room is "A Small Bridge" (map id 11526), which is also the current room.

**What is drawn:**
- **Ground:** Muddy, pale-brown ground with a sandy-yellow yard in the lower centre. Grassy terrain fades into the distance at the top.
- **Bridge:** A raised wooden plank walkway with timber posts runs diagonally across the middle, from lower left to upper right. It crosses a small teal water pool (the water is visible under the planks at centre-right).
- **East (right of view):** A large grey stone building with a steep dark slate roof, wooden door and framed windows, set on a paved stone area. This is the building the request means.
- **North (far, centre-back):** A tall grey stone building with a dark roof and a white-walled building with a brown roof. A round stone tower sits at top left.
- **South/west (lower left):** Low white stone walls and a stable-like area with wooden stall fences and pens. A white stone building with a brown roof sits at left.
- **Props:** A small stone block or pillar sits on the right of the bridge; a few rocks and a mound are on the yard.
- **Figures:** One small figure stands on the bridge (the player).
- **Labels:** No 3D labels. The minimap at top right shows room names around Tharbad.

**What looks wrong against the request:**
- The large east building (right of view, around the middle-right) stands on paved ground that doesn't clearly connect to the bridge room's exits. The request says it should not appear there. It is likely a stray building placed in an east neighbour room, not part of the bridge.
- The stable/pen structures on the lower left and the wall pieces near the water look like they belong to the OLD WALL KIT reminder mentioned in the request. Their placement is unclear.

**Also seen:** The bridge planks appear partly sunk into the mud and over the water, as the room text describes. A low wall segment in the lower left looks cut off at its edge.

**Likely target:** The east building, most likely in a room east of "A Small Bridge" (11526) via its "unknown" or east exit. I am fairly sure of the bridge room as the viewed room, but I cannot name the eastern room from the context given.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1717.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1590

The same report of the user, already built there and handed over for the bake of 29 December
