---
id: "MAPEDIT.1363"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "955d0958f479a427d79badb36231dca6"
requested_at: "2026-12-05T01:22:43Z"
closed: "2026-12-12"
---

# MAPEDIT.1363 — I think this is also some misread of the map here. N and N W are still High Moors rooms. Only if you

## Request and captured context

```json
{
  "context": {
    "current_room": "7491",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7491"
  },
  "created_at": "2026-12-05T01:22:43Z",
  "description": "I think this is also some misread of the map here. N and N W are still High Moors rooms. Only if you do seek rivendenn in them, you occasionally get transfered into the rivendell rooms. the rivendell rooms also lead back into this rooms. I think this is some room data reading issue here",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 251986,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        5776.19,
        75.93,
        732.15
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "955d0958f479a427d79badb36231dca6",
  "rooms": [
    {
      "authored": {
        "centre": [
          387,
          -78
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
          387,
          -78,
          5.8695650100708
        ]
      },
      "key": "mume:7711490",
      "map_id": "7491",
      "mmapper_cell": [
        387,
        -78,
        0
      ],
      "name": "High Moors"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:22:49.618Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (5776, 76, 732), looking north (heading 0) and tilted down about 46°, with a 40° field of view. The viewed and current room is High Moors (map id 7491). The player marker sits on this room's tile, slightly below the centre of the picture.

**What is drawn:**
- **Ground (centre and south of view):** Dry tan-orange dirt with pale grey-white snow patches and scattered dark pebbles. A dirt track runs north-south on the left (around x 520-560), and a second track curves along the right edge.
- **North (far, top of view):** A large grey cliff face with a waterfall-like streak near the top centre, and rocky ledges with sparse shrubs.
- **Near north (mid-view):** A low stacked-stone wall (around x 730-860, y 255-285), a short wall piece on the left (x 530-570), and a small wooden or tent-like frame (x 590-660). A grey stone post stands at about x 720, y 350-380.
- **Boulders:** Large brown rocks at about x 630-700, x 390-500 (left), and x 865-955 (right of centre), plus a grey slab near x 880-910.
- **East and north-east:** Green grassland with dark-green trees, and teal water visible at the top right and top centre-right.
- **Labels and markers:** The text "Rivendell" floats above the large boulder near the centre-left (around x 700-760, y 435). A small down-arrow marker sits at about (830, 445) and a player marker at about (833, 540).

**What looks wrong against the request:** The "Rivendell" label is drawn on the High Moors tile at the centre-left boulder. The request says this room is High Moors, and that only seeking Rivendell occasionally moves the player into the Rivendell rooms, so this room should be labelled High Moors, not Rivendell.

**Also seen:** The down-arrow near the centre looks like an exit marker, but the request does not name an exit. The grey slab and stone wall pieces may be walls or props; the picture alone does not show whether they are room walls or boundary objects.

**Likely target:** High Moors 7491 (the viewed and current room). Confidence is moderate-high for the room, but the north and north-west High Moors rooms named in the request are not in the captured context, so I cannot check them.

_Read at intake on 2026-12-05 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1363.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Decisions and evidence

- 2026-12-05, the user: the seek transfers are "no exits" movement the map recorded as exits; corrected as transfer links in FIX.927's corrections table (see there, with the user's words and the 8 exits).

- 2026-12-05, Bake reshaping: 7491's north exit is the Rivendell transfer (17786, 48 cells away); the room in the next cell north, 7488 High Moors, leads in by a one-way (south -> 7491). The bake draws 7491:north as a Portal's way in and 7488:south as a portal with no partner. Map-wide 210 such sides (111 with a far exit). Audit of the exit reading: storage `exits-audit/FINDINGS.md`.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
