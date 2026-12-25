---
id: "MAPEDIT.1332"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a810ee749b9e026b59f200483ff1f01"
requested_at: "2026-12-01T21:01:55Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 171bb4170e6b3c97 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1332 — move the room next to its western room. also it must be in the same instance as western room

## Request and captured context

```json
{
  "context": {
    "current_room": "114101",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114101"
  },
  "created_at": "2026-12-01T21:01:55Z",
  "description": "move the room next to its western room. also it must be in the same instance as western room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 73206,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        7307.38,
        60.05,
        1972.73
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "2a810ee749b9e026b59f200483ff1f01",
  "rooms": [
    {
      "authored": {
        "centre": [
          483,
          -155
        ],
        "frame": "space:hidden-orkish-outpost",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:hidden-orkish-outpost",
        "position": [
          483,
          -155,
          0
        ]
      },
      "key": "mume:647885",
      "map_id": "114101",
      "mmapper_cell": [
        483,
        -155,
        0
      ],
      "name": "Giant Pile of Garbage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:02:12.233Z"
  }
}
```

## What the picture shows

1. **View:** An overhead camera looking down at about 46 degrees, with north at the top of the image (heading 0). The view is high and wide, and a dark olive-green haze covers most of the frame. A small teal marker sits near the centre of the lit patch, which is probably the viewed room, though this is a guess.

2. **What is drawn:**
   - **Centre patch (around x 690-920, y 400-630):** a pale grey-green ground area with dark shrubs and trees at its east and south edges. A low wall with orange-brown stones runs along the north edge, around x 690-770, y 415-425. A thin pale wall or post line lies on the east side, near x 900, y 440-490.
   - **Left (west):** a large building with a tan, sloped roof and grey walls. Below it is a cobbled stone courtyard with a dark doorway or gate. Trees and shadows sit above and beside it, near the top-left.
   - **Background:** flat olive-green ground, with dotted dithering around the shrubs and the central patch. This reads as fog or unexplored shading.
   - No figures or readable labels are visible.

3. **What looks wrong against the request:** The request asks for the room to sit next to its western room in the same instance. The centre patch and the left building are separated by a wide band of empty green ground, so they do not appear adjacent here. Also seen: the whole scene is washed out under the haze, and the dotted fog hides the room edges, so exits cannot be read.

4. **Likely target:** The viewed room "Giant Pile of Garbage" (map id 114101) is most likely the centre patch with the teal marker. Confidence is moderate. The western room is not named in the context, so the building on the left cannot be matched to a map id from this text alone.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-12-21 (batch 1221): spec ready, not applied

Giant Pile of Garbage 114101 moves from (483,-155) to (481,-154), storey 0, one cell east of Labour Yard 114102 (480,-154), its way west. Both rooms are already members of space:hidden-orkish-outpost; the north door to Falling Ridge 114098 is unchanged. Spec: tools/place_by_hand/mapedit_20261221_cavern_garbage.json on mapedit/1221-cavern-garbage; the hand layer is not applied yet (the batch lead applies it). Checked offline: tests.test_specs_apply, no newly separated exits. Undo: drop the 114101 line. Visual acceptance: pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the move landed (data/overlays/layout_hand.json puts 114101 at 481,-154 next to 114102 at 480,-154; room_changes: changed), but no picture shows the room borders: the 'garbage' label is a prop's label, not the room, and in 114101-play-west (top = west) it is on the north fence, not the east; nothing shows which ground is Labour Yard 114102, and 114101-side-west (the view west) is too dark (mean 16 of 255). Instance membership cannot be seen in stills
Missing view: room 114101 at eye height in daylight looking west toward Labour Yard 114102, room labels or borders on, showing the two rooms touching; the same from 114102 looking east

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
