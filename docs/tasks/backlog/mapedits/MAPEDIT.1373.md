---
id: "MAPEDIT.1373"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "31de4500f2a438d88df2308c9c870c86"
requested_at: "2026-12-08T20:38:30Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 e7fe326254fe4ca7 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1452"
closed: "2026-12-16"
---

# MAPEDIT.1373 — there should be no walls to the south i think. Also there is some strange exit closing the door to t

## Request and captured context

```json
{
  "context": {
    "current_room": "11602",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11602"
  },
  "created_at": "2026-12-08T20:38:30Z",
  "description": "there should be no walls to the south i think. Also there is some strange exit closing the door to the south. And the doors to the north do not open up",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 166484,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.7,
      "looking_down_degrees": 36.4,
      "position": [
        2980.03,
        24.21,
        2642.57
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "31de4500f2a438d88df2308c9c870c86",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -198,
          0
        ]
      },
      "key": "mume:3763182",
      "map_id": "11602",
      "mmapper_cell": [
        248,
        -173,
        0
      ],
      "name": "Outside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:38:36.329Z"
  }
}
```

## What the picture shows

**View**

The camera stands south of the viewed room, looking almost due north (heading 352.7°) and tilted down about 36°, at a height of about 24 units. The viewed room is 11602, "Outside the South Gate of Tharbad", which sits in the lower middle of the picture. The player's figure and a cyan selection ring stand on its paved floor, near the centre.

**What is drawn**

- **Ground:** flat olive-green terrain all round.
- **Viewed room (11602):** a grey-brown cobblestone square. Its west side has a low stone wall, and its east side has a taller stone wall.
- **South side (near the camera):** a stone wall with two recessed dark doors, one left of centre and one right of centre. Between them is a solid stone block section. Faint grey, semi-transparent slabs sit at the south-west and south-east corners.
- **North side (far):** white ornate balustrade walls run left and right. A gap in the centre shows dark paving, with no door panel visible.
- **Beyond the north:** a plain white panelled wall, a stone-bordered sunken garden to the north-east, a round tower at top left, and a tan building at top centre.

**What looks wrong against the request**

- **South walls:** the request says there should be no walls to the south. The south side has a full stone wall with two doors and a solid central block section, so the south wall is present where the request says it should not be.
- **Strange south exit:** the centre of the south wall is a solid block section rather than an opening. This is probably the "strange exit" the request describes, but I can't confirm the exit's data from the picture.
- **North doors:** the north gap is open dark paving with no door visible, which fits "doors do not open".

**Also seen**

Semi-transparent grey slabs at the south corners look like stray or ghost geometry.

**Likely rooms**

Only room 11602 was captured, so the request most likely points at it (fairly confident, about 70%). I can't name neighbouring rooms from this picture.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1373.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-16 by MAPEDIT.1452

A fresh request on the same room (MAPEDIT.1452, 2026-12-16) carries its ask; the page shows the new one only (FIX.791 step 6).

## Acceptance 2026-12-16: done

The user's words (tools/accept.py, 2026-12-16-1802.json):

> I added a new ticket, closing this one
