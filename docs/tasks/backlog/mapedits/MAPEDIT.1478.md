---
id: "MAPEDIT.1478"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7c752f5b0e5fb8cd82fa685388f9cdcb"
requested_at: "2026-12-19T23:31:51Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
---

# MAPEDIT.1478 — The buildings, i guess are sinking in the terrain. I see roofs here

## Request and captured context

```json
{
  "context": {
    "current_room": "117094",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117094"
  },
  "created_at": "2026-12-19T23:31:51Z",
  "description": "The buildings, i guess are sinking in the terrain. I see roofs here",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 153614,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 9.8,
      "looking_down_degrees": 20.3,
      "position": [
        3380.24,
        19.72,
        1266.8
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "7c752f5b0e5fb8cd82fa685388f9cdcb",
  "rooms": [
    {
      "authored": {
        "centre": [
          238,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          238,
          -111,
          0
        ]
      },
      "key": "mume:6681408",
      "map_id": "117094",
      "mmapper_cell": [
        238,
        -111,
        0
      ],
      "name": "West Gate of Bree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:31:57.631Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands high and behind the scene, looking north with a heading of about 10° (slightly east of north) and tilted down about 20°. The viewed room is 117094, West Gate of Bree. The player's position is not clear from the picture. The camera position (x 3380, z 1267) does not obviously match the room's display position (238, -111), so the link is uncertain.

**2. What is drawn:**
- **Ground:** Mostly green grass. Brown earth terraces with stepped edges cut across the left half. A sandy-beige yard lies centre and right, and grey cobblestones fill the right side.
- **Centre:** A dark wooden house with two windows and a dark roof. Its front is open toward a stone-coloured yard, and a figure stands near the doorway.
- **Walls:** A tan, block-like wall runs left to right across the middle and bottom-left. A wooden fence sits far left. A hedge runs along the middle and bottom.
- **Right:** A large yellow thatched building with a beige front and a brown door. Further right is a half-timbered blue-walled house.
- **Back:** Several thatched and grey-walled houses, with pointed roofs, sit along the rear. A small well stands on the cobbles at right.
- **Props and figures:** A small figure stands on the sand, a wooden signpost-like post stands at centre-right, and there are bushes and trees at far left.
- **Labels:** None visible.

**3. Against the request:** The request says buildings seem to sink and roofs show. In the picture, the cream-coloured pyramid roof at bottom centre-right has no visible walls beneath it. This suggests its walls lie below the ground. The large dark house and the thatched house at right look correctly grounded, so the sinking may be limited to a few buildings.

Also seen: a grey box-like slab at the dark house's doorway, which may be a crate or a stray block. The brown terrace steps look like floating or sunken ground pieces. The tan wall has a gap near the centre.

**4. Likely pieces:** The request most likely points at the cream-roofed building in the bottom foreground, or whatever building sits there, within room 117094's area. Confidence is low (about 40%), since only room 117094 was captured and its coordinates do not clearly match the camera.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1478.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
