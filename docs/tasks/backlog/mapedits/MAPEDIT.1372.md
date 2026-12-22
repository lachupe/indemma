---
id: "MAPEDIT.1372"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bd6823751c1961a37b3a08bd77230a42"
requested_at: "2026-12-08T00:38:00Z"
closed: "2026-12-12"
---

# MAPEDIT.1372 — screenshot

## Request and captured context

```json
{
  "context": {
    "current_room": "61",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "61"
  },
  "created_at": "2026-12-08T00:38:00Z",
  "description": "screenshot",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 28618,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.4,
      "looking_down_degrees": 14.3,
      "position": [
        -59.21,
        -1.11,
        116.75
      ]
    },
    "format": "webp",
    "height": 1179,
    "width": 1822
  },
  "request_id": "bd6823751c1961a37b3a08bd77230a42",
  "rooms": [
    {
      "authored": {
        "centre": [
          22.5,
          -40.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          2,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          22,
          -41,
          -2
        ]
      },
      "key": "mume:3549726",
      "map_id": "61",
      "mmapper_cell": [
        22,
        -38,
        0
      ],
      "name": "Gabil Felak"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "896dd765",
    "client_version": "0.1.0",
    "world_key": "",
    "received_at": "2026-12-08T00:38:10.229Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands on snowy ground south-west of the building and looks almost due north (heading 6.4°, slightly east of north), tilted down about 14°. The eye is low, at about y = -1. The player figure stands in the middle foreground, facing the building. The viewed room is 61, Gabil Felak.

**2. What is drawn:**
- **Ground:** Dark grey-blue snow covers the whole foreground and midground, with a warm light pool around the player.
- **Ahead (north):** A large snow-capped rock mass fills the upper centre. Its face is carved into a stone facade with a central doorway. The doorway is dark, with a raised chevron-patterned lintel and two square pillars carved with notches.
- **Left and right of the doorway:** Smaller stone pillar-shelters with chevron tops stand on each side. A low dark stone wall runs along the far left.
- **Right (north-east):** A small shrine-like structure with a horned or ram-like ornament sits on top. A grey stone block or pedestal stands beside the main facade.
- **Ground decals:** Dark brown rectangular patches lie at left-centre and lower right.
- **Figure:** The player stands on a cyan selection ring.
- **Labels:** White-yellow letters A, W, S and D sit around the view as direction or key hints.

**3. What looks wrong:** The request contains only "screenshot", so there is nothing to check against it.
- **Also seen:** The brown rectangular decals look like flat tiles that may be floating or sunk into the snow. The lower-right one is especially isolated. The snow shading on the far right changes abruptly at the edge of the rock, which may be a terrain seam.

**4. Likely target:** Room 61, Gabil Felak (mume:3549726). I am moderately sure, because the building is the viewed room. Its display position is about 120 units north of the camera and 80 east of it, so the facade is probably the room's own wall. The brown decals are a guess: they may be unrendered or stray pieces of this room's floor.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1372.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 61 "Gabil Felak" (the Blue Mountains, CITY, data/map/rooms/000.txt): a cavern hall of the Dwarves with a miniature mountain to the north.
- The ticket text is just "screenshot". The intake picture shows the stone facade with a central doorway, side shelters and a few brown flat patches that may sit on the snow (a guess).
- Reply: please say in words what looks wrong in this picture. If the player files again with words it becomes a new ticket.
- Nothing established from the repo; closed as answered with no action.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed as stale. Nothing matching found on main (walls, surfaces and layout were rewritten since the request); a fresh report with a picture opens a fresh ticket.
