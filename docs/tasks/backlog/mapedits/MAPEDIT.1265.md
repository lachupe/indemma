---
id: "MAPEDIT.1265"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "574a5901c9917eaa96927c2ce506669c"
requested_at: "2026-11-28T00:32:37Z"
stage: "user"
branch: "mapedit/misty-west-1129@219116b24"
stage_note: "verified by shots 2026-11-30: The Covered Bridge 118836 now stands short on the river banks across the water instead of lying long over the field."
---

# MAPEDIT.1265 — why is this bridge still not placed where it belongs?on the banks of the river, where the exits N an

## Request and captured context

```json
{
  "context": {
    "current_room": "118836",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118836"
  },
  "created_at": "2026-11-28T00:32:37Z",
  "description": "why is this bridge still not placed where it belongs?on the banks of the river, where the exits N an S, to the bridge are",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 66704,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 332.1,
      "looking_down_degrees": 28.7,
      "position": [
        5412.06,
        32.32,
        1525.85
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "574a5901c9917eaa96927c2ce506669c",
  "rooms": [
    {
      "authored": {
        "centre": [
          363,
          -128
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
          363,
          -128,
          1.76800000667572
        ]
      },
      "key": "mume:5225498",
      "map_id": "118836",
      "mmapper_cell": [
        363,
        -128,
        0
      ],
      "name": "Covered Bridge over Loseithel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:32:45.232Z"
  }
}
```

## What the picture shows

**View:** The camera sits high, about 32 units up, looking down about 29° toward the north-northwest (heading 332°). The viewed room is 118836, "Covered Bridge over Loseithel", and the player stands on the open walkway near the middle of the picture.

**What is drawn:**
- **Water:** A dark green river fills the left (west) side, with a muddy bank and reeds along its edge.
- **Covered section:** A large brown wooden roof with dark underside sits in the lower-left (south-west), over the water's edge.
- **Open walkway:** A plank deck with red-brown rails runs from the covered section up and to the right (north-east), ending near a rocky bank in the centre-top.
- **Right side (east):** Open grassland with a small wooden lookout or well-like structure with a shingled roof, a fence line at the top-right, and a conifer near the top-centre.
- **Banks:** Rocks and low shrubs line the land on the upper-left, and a rocky cliff rises behind the water on the left.
- **Lines:** Two thin yellow outlines (a zigzag at the top-centre and a long line at the lower-left) look like room-border or exit overlays. They are not solid geometry.
- **Figure:** A small player figure stands on the walkway, lit by a warm glow.

**What looks wrong against the request:**
- The request says the bridge should lie on the river banks, with exits north and south leading onto it. In the picture, the bridge runs diagonally from south-west to north-east, not along the north-south axis. Its far end lands on the eastern grass, not on a bank that an exit would reach. To match the request, the bridge should be rotated to run north-south and sit across the water with its ends on the north and south banks (this is a guess from the picture alone).
- The covered section appears to overhang or sit partly on the water rather than resting on a bank.

**Also seen:** The yellow overlay lines cross the terrain at odd angles, and the far end of the walkway appears to stop short of any clear bank.

**Likely target:** Room 118836 "Covered Bridge over Loseithel" (map id 118836). I am fairly confident (about 80%) this is the room the request means, since it is the only room captured and the viewed room.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. Both Covered Bridge rooms moved into the river cell between the banks (362,-128): 118836 the north half, 118835 the south half, both `over` Under a Covered Bridge 118832; north meets 118837, south 118834; the Guardroom portal is now in the freed cell east (363,-128). Watch the landing's found refresh (the 1107 batch noted a refusal for such a move). Undo: drop the 118835/118836 lines. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.
