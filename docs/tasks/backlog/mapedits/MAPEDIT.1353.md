---
id: "MAPEDIT.1353"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9d9aaf483195548a7fb97d1d36aeb517"
requested_at: "2026-12-02T22:01:36Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 c502b9b1c205d898 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1353 — make this room an instance, i guess

## Request and captured context

```json
{
  "context": {
    "current_room": "8463",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8463"
  },
  "created_at": "2026-12-02T22:01:36Z",
  "description": "make this room an instance, i guess",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 157458,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 320.9,
      "looking_down_degrees": 69,
      "position": [
        6929.84,
        136.26,
        291.97
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "9d9aaf483195548a7fb97d1d36aeb517",
  "rooms": [
    {
      "authored": {
        "centre": [
          458,
          -52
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
          458,
          -52,
          16.25
        ]
      },
      "key": "mume:1444696",
      "map_id": "8463",
      "mmapper_cell": [
        458,
        -53,
        0
      ],
      "name": "A Deep Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.526Z"
  }
}
```

## What the picture shows

**View:** An oblique, high aerial camera looking northwest (heading about 321°) and tilted down about 69°. It sits roughly 136 units up, far east of the captured room, so the view centre is only a short distance ahead of the camera. The room, A Deep Valley (map id 8463, mmapper cell 458, -53), is about 6,400 units away and sits at the edge of the 40° field of view, if at all. The viewed room is probably not the one at the picture's centre, so the capture is unreliable for placing this room. The room's stated display height is -52 and the camera is at 136, so the room is well below the camera.

**What is drawn:**
- **Left/west:** A dark green river runs from the top-left corner down to the centre, with steep brown and orange rock cliffs along its west bank. A grey boulder sits on a ledge at the far left.
- **Centre:** The river widens into a dark green pool. A brownish sloped wedge (near 695,435) and a cluster of brown sawtooth spikes (near 550,560) stand on the banks.
- **Right/east:** Pale tan sand and dry ground, grey rock walls, and scattered boulders with grass patches.
- **Lower right:** A grey stone strip crosses the water diagonally, like a bridge or causeway.
- **Ground:** Grey-white rocky terrain with thin pale path lines in a grid pattern.
- **Markers:** Several cyan arrows (around 333,375; 703,415; 716,460; 588,533; 835,697), a red marker (around 636,490), yellow arrows pointing up or down (around 685,72; 982,105; 1054,90), and a black-and-yellow down-arrow tile near 840,195. These look like exit or direction markers rather than scenery.

**What looks wrong against the request:** The request asks to make this room an instance, which is not visible in the picture. No instance marker or room label is shown, and the only room-like feature I can see is the river pool. I can't tell from the picture which tile is A Deep Valley.

**Also seen:** Arrow markers floating above the ground, a brown wedge that appears to float over the water, and a grey stone strip with no clear end over the river.

**Likely target:** Room 8463 (A Deep Valley) is the most likely target because the context names it as both current and viewed. Confidence is low, about 40%, because the camera is far from the room and the centre of the image is not that room. The pool or river tile at the centre is the most probable visual match, but this is a guess.

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1353.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
