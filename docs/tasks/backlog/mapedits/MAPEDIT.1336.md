---
id: "MAPEDIT.1336"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "128e185210eb00f9e7c15f75f0952a58"
requested_at: "2026-12-01T21:28:19Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 4a3c61ef68cd8a55 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1336 — this valley does not have to be that deep down

## Request and captured context

```json
{
  "context": {
    "current_room": "8552",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8552"
  },
  "created_at": "2026-12-01T21:28:19Z",
  "description": "this valley does not have to be that deep down",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 170372,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 343.2,
      "looking_down_degrees": 77.3,
      "position": [
        6862.46,
        157.01,
        173.91
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "128e185210eb00f9e7c15f75f0952a58",
  "rooms": [
    {
      "authored": {
        "centre": [
          456,
          -45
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
          456,
          -45,
          10.7336959838867
        ]
      },
      "key": "mume:7370051",
      "map_id": "8552",
      "mmapper_cell": [
        458,
        -38,
        0
      ],
      "name": "Mountain River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:28:25.513Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 343°, a little west of north) and points almost straight down (77° below horizontal). It stands about 157 units up, so the frame covers a wide area of valley. The viewed room is 8552 "Mountain River," which is probably the dark green water strip running across the centre of the picture. This is a guess; the water is the only feature that fits a river room.

**What is drawn:**
- **River (centre):** A dark green water channel runs diagonally from left-centre to the right, widening in the middle and ending near a small cyan ring at the right end.
- **Valley walls:** Steep, dark grey rock faces fill the upper-left and top of the picture. They rise sharply from the river edges, so the valley looks deep.
- **North bank (upper-centre):** A tan, lighter ground area with a small white-walled building with a red-brown checkered roof.
- **South bank (lower-centre):** Grey stone ground with a grate or hatch near the bottom centre and a light-grey path or road.
- **East (right):** A white-walled structure beside the river's east end, a brown dirt strip, and a faint track running diagonally.
- **Small yellow up-arrows:** Scattered across the picture (left, lower-left, centre-bottom, right), probably exit or stair markers.

**What looks wrong against the request ("this valley does not have to be that deep down"):**
- The valley walls on the north and west sides rise very steeply above the river, and the river bed sits low between them. This is most likely the exaggerated depth the request refers to; the floor of the valley near 8552 should probably be raised.
- Also seen: the upper-left cliff has jagged, stepped edges; the grate on the south bank and the cyan ring at the river's east end look like isolated markers; the yellow arrows are scattered over the terrain rather than attached to specific rooms.

**Likely target:** Room 8552 "Mountain River" (the viewed and current room). Confidence: moderate for the room, moderate-to-high that the request concerns the valley depth around it.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.798: how deep the valley may be (statements by_at_most); this ticket is the depth the user wants. The request was REQ of the root-cause folder 2026-12-02.

## Outcome 2026-12-21: ready, not applied

Height lines ready (branch mapedit/1221-crack-valley, HS.1017-1022 reserved; not in the branch, the lead adds them). Bridge 8537 stands 12.2 over river 8552 in the current bake; the lines ask 3 to 4, with 8553-8556 following half a unit apart and the landing 8557 kept over 8556. FIX.798 proposed about 3 under the bridge; the user gave no number. Undo: delete HS.1017-1022. Unproved: bake. Visual acceptance: pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): only top-down and high oblique pictures exist; they cannot show the depth. In 8552-down and 8552-close the bridge planks show through the water around the player, so the river is not visibly far below the deck as DeepSeek says; no picture shows the drop at eye height
Missing view: room 8552 Mountain River, eye height on the river bank looking at bridge 8537, showing the deck-to-water height and the valley walls

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
