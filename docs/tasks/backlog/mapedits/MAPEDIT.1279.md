---
id: "MAPEDIT.1279"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4db92616a4862ed96b8a6228d11a5bf6"
requested_at: "2026-11-28T00:53:23Z"
stage: "user"
branch: "mapedit/misty-west-1129@219116b24"
stage_note: "verified by shots 2026-11-30: In the Shadowy Lake 14674 is drawn as its own small lake space with stones round it (orbit shows only the instance)."
---

# MAPEDIT.1279 — this room is below the room W, and east of it is an instance with stones as entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "14674",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14674"
  },
  "created_at": "2026-11-28T00:53:23Z",
  "description": "this room is below the room W, and east of it is an instance with stones as entrance",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 170148,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.7,
      "looking_down_degrees": 53.4,
      "position": [
        5218.71,
        76.7,
        2215.57
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "4db92616a4862ed96b8a6228d11a5bf6",
  "rooms": [
    {
      "authored": {
        "centre": [
          352,
          -172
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
          352,
          -172,
          9.95923900604248
        ]
      },
      "key": "mume:3536457",
      "map_id": "14674",
      "mmapper_cell": [
        352,
        -172,
        0
      ],
      "name": "In the Shadowy Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:53:31.416Z"
  }
}
```

## What the picture shows

**View:** An elevated camera looking down at about 53° from the north-facing heading (0.7°, roughly north). The viewed room is 14674, "In the Shadowy Lake," at map position (352, -172, 0). The camera sits high above the room, and the room is roughly central in the frame.

**What is drawn:**
- **Ground:** Pale sandy-grey terrain covers most of the frame, with ridged and streaked textures, especially to the right (east) and along the bottom.
- **Water:** A large dark teal lake fills the centre and centre-right, with a lighter shoreline. A second, smaller dark lake sits on the left (west), beside a tan cliff face. A narrow channel of water runs upward from the centre-top.
- **North (top of frame):** A tan rock ridge and cliff band runs across the top, with scattered green trees on its slopes and a grey rock outcrop jutting into the lake near the top centre. There is a small dark triangular opening at its base (around x 745, y 300), which may be a cave or passage. This is a guess.
- **East (right):** Open pale ground, with a dark rock face at the far top-right corner.
- **South (bottom):** Dense olive-green tree canopy along the lower left and centre, with boulders on the shoreline. A cluster of tan and grey boulders sits at the bottom centre (around x 650–880, y 620–720), which could be the "stones" entrance in the request. This is a guess.
- **Props:** Round boulders line the east shore of the lake; more boulders cluster at the west edge.
- **Markers:** A black arrow icon on the left water (around x 140, y 425) and a small white down arrow (around x 205, y 462). These look like direction or exit markers.

**What looks wrong against the request:** The request says the room lies below room W and that an instance with stone entrance lies east of W. Only room 14674 was captured, so I cannot confirm either relation from the picture. The boulder cluster at the bottom centre is the only candidate for the "stones" entrance, and that is a guess.

**Also seen:** The black and white arrow markers appear to stand for exits, and they sit over the water, not on any path. The lake edges look smooth without visible walls, and the dark triangle in the north rock could be an unlabelled opening.

**Likely target:** Room 14674 "In the Shadowy Lake" (map id 14674) is the viewed room and most likely the subject of the request. Confidence is moderate. The W room and the stone-entrance instance are not in the context, so I cannot name them.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. In the Shadowy Lake 14674 now a storey under Shadowy Lake 14640 (351,-172,-1); the Strange Cave instance stays east of it (front 14674 east, portal now at (352,-172)). The stones entrance look was not changed: the readings already say the way in is through hidden stones (cave mouth); not checked in a bake. Undo: drop the 14674 line. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.
