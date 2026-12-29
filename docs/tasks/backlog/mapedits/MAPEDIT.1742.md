---
id: "MAPEDIT.1742"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b0ce2ac87a6c39c610363ed633de7349"
requested_at: "2026-12-29T01:16:37Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1742 — again, no other roofs open up

## Request and captured context

```json
{
  "context": {
    "current_room": "3764",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3764"
  },
  "created_at": "2026-12-29T01:16:37Z",
  "description": "again, no other roofs open up",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 150156,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.4,
      "looking_down_degrees": 33.8,
      "position": [
        3247.67,
        34.26,
        -410.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b0ce2ac87a6c39c610363ed633de7349",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -6
        ],
        "frame": "space:minas-brethil",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:minas-brethil",
        "position": [
          229,
          -6,
          0
        ]
      },
      "key": "mume:184276",
      "map_id": "3764",
      "mmapper_cell": [
        229,
        -6,
        0
      ],
      "name": "Inside the Gates"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:26:09.304Z"
  }
}
```

## What the picture shows

**View**
The camera stands high, south of the courtyard, looking north (heading about 0.4°, so north is up on the map) and tilted down about 34°. The player stands in **Inside the Gates** (map id 3764), the room in the centre-bottom of the view, marked by the figure and cyan ring on the cobbles.

**What is drawn**
- **Viewed room (centre):** a cobbled courtyard in grey-brown, open to the sky. Its walls are pale stone, with a dark archway and a ramp or stair in the north-centre.
- **Ground:** tan, sandy terrain surrounds the complex. A strip of green grass lies to the south, and a darker path runs down the bottom of the view.
- **Neighbouring rooms, west and east (left and right, mid-view):** large flat grey roof slabs cover the buildings, with thick pale walls under their edges.
- **North (far):** a walled building with an open top, a dark window and a large doorway, plus a raised grey roof slab at the back.
- **Props and figures:** the player figure at the courtyard centre. Hanging weapons and shields are visible on the north walls. The bottom-left has a small figure or post.
- **Labels:** the room name "Inside the Gates #3764" and exits "north, east, [south], west" in the overlay. The south exit is bracketed, and "s: door" is listed.

**What looks wrong against the request**
The request says "again, no other roofs open up". The neighbouring roof slabs, west (left, mid-view, roughly x 380–880), east (right, roughly x 1120–1690) and north (the raised slab behind the gate, upper centre), all stay closed and solid. They should open or lift away when the player is inside, as the courtyard's own roof is shown open. The request suggests this happens again, so the roof-open rule is not applied to the other rooms.

Also seen: the walls of the surrounding roofs look thick and overlap the courtyard edges at the south-west corner.

**Likely target**
The request most likely points at the roofs of the rooms adjacent to 3764 (the west and east blocks and the northern slab). The captured context names only room 3764, so the exact neighbouring room ids are not known. Confidence: fairly high that it is the adjacent roofs; low on their ids.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1742.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there
