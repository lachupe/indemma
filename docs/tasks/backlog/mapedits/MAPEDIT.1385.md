---
id: "MAPEDIT.1385"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6bfbb87dfd2930b9f14de4a974db292c"
requested_at: "2026-12-08T21:17:33Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 20285453847b26c1 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1455"
closed: "2026-12-16"
---

# MAPEDIT.1385 — huge slab is back. to the north. It is also back in double - there are two of them. And none of them

## Request and captured context

```json
{
  "context": {
    "current_room": "3029",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3029"
  },
  "created_at": "2026-12-08T21:17:33Z",
  "description": "huge slab is back. to the north. It is also back in double - there are two of them. And none of them moves when I open exit north",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 244332,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 14.7,
      "looking_down_degrees": 42.1,
      "position": [
        2534.28,
        27.7,
        729.55
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "6bfbb87dfd2930b9f14de4a974db292c",
  "rooms": [
    {
      "authored": {
        "centre": [
          185,
          -79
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
          185,
          -79,
          0.67531418800354
        ]
      },
      "key": "mume:517309",
      "map_id": "3029",
      "mmapper_cell": [
        185,
        -79,
        0
      ],
      "name": "In a Farm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:17:39.894Z"
  }
}
```

## What the picture shows

**View**

The camera looks north-northeast (heading 14.7°) from about 27.7 units up, tilted 42° down, with a 40° field of view. The viewed and current room is 3029, "In a Farm" (mmapper cell 185, -79, 0). The player's marker, a small figure in a cyan ring, stands near the centre of the picture.

**What is drawn**

- **Ground:** Green-grey grass with tufts of taller grass and flowers. A dirt road runs east-west across the top, and a river with rocks lies along the far top edge and top-right corner.
- **North (far, centre-left):** A horizontal grey stone wall runs east-west. Two slabs stand against it:
  - A large, flat, cream/yellow slab (about x 600–760) with small posts along its top edge, sitting at the wall's west end.
  - A taller grey block (about x 815–910) set in the wall line.
- **Wall ends:** Stone wall meets a brown wooden fence that runs west and east, then turns south at the right edge.
- **South-west (left, mid-ground):** Two dark openings in a short stone-edged wall run south from the fence, one above the other.
- **Centre-south:** A pale square platform with a rounded, rough stone mound on it.
- **Right:** A small orange signpost, and a dirt track running east.
- **Label:** "The Brandywine" in the top-right corner.

**What looks wrong**

- **Huge slab (north):** The request says the slab is back in the north and doubled. The picture shows two slabs in the north wall: the cream one at the west end and the grey block beside it. Both should not be there. The request does not say what they should become.
- **Slabs not moving:** The request says neither moves when the north exit is opened. The picture cannot show exit behaviour, but the two slabs sit flush in the wall line, so the north opening is likely blocked by them.

**Also seen**

- The cream slab looks like a flat plane floating above the wall base, with posts on top.
- The two dark openings to the south-west look like unfinished or overlapping wall edges.
- The grey-green square platform under the mound looks like a separate ground piece.

**Likely target**

Room 3029 "In a Farm", its north exit and the wall with the two slabs. Confidence: moderate. The wall and both slabs lie directly north of the player, and the room is the only one captured.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1385.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-16 by MAPEDIT.1455

A fresh request on the same room (MAPEDIT.1455, 2026-12-16) carries its ask; the page shows the new one only (FIX.791 step 6).
