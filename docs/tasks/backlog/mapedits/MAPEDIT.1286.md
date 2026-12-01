---
id: "MAPEDIT.1286"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ee3cffc8f5999941011bd355d9d52bd0"
requested_at: "2026-11-28T01:04:21Z"
stage: "user"
branch: "mapedit/misty-west-1129@219116b24"
stage_note: "verified by shots 2026-11-30: Shadowed Path 13421 now lies in the open land with grass and tracks round it; before it floated on a flat plate over the void."
---

# MAPEDIT.1286 — this place is quite broken. 1n has no walls, wn has a roof, but it is probablz a cave. Anyways. Take

## Request and captured context

```json
{
  "context": {
    "current_room": "13421",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13421"
  },
  "created_at": "2026-11-28T01:04:21Z",
  "description": "this place is quite broken. 1n has no walls, wn has a roof, but it is probablz a cave. Anyways. Take this and western rooms out of the instance and place them next to eastern room, where they belong. W N becomes entrasnce to the instance, one instance for all rooms starting N",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 37116,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.1,
      "looking_down_degrees": 44.2,
      "position": [
        4936.65,
        40.52,
        1960.76
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "ee3cffc8f5999941011bd355d9d52bd0",
  "rooms": [
    {
      "authored": {
        "centre": [
          335,
          -155
        ],
        "frame": "space:hall-of-celebration",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:hall-of-celebration",
        "position": [
          335,
          -155,
          0
        ]
      },
      "key": "mume:7737345",
      "map_id": "13421",
      "mmapper_cell": [
        335,
        -155,
        0
      ],
      "name": "Shadowed Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:04:27.957Z"
  }
}
```

## What the picture shows

**View:** Camera at about (4937, 41, 1961), heading 6° (roughly north, north up on the map), looking down about 44° from a raised position. The viewed and current room is Shadowed Path (map 13421). The player marker, a small red figure with a cyan ring, stands near the centre of the room's ground.

**What is drawn:**
- **Ground:** A large, flat, pale olive-grey tile patch fills the centre, with a darker olive plane beyond it.
- **North (far):** A large building with a brown shingled pitched roof and a small chimney at its top-left. Beneath its western edge, orange-lit rubble shows at ground level.
- **Northeast (far, right):** A rock-walled enclosure with a rough brown stone floor and a raised, uneven stone rim. It looks like a cave or pit, not a roofed room. A yellow down-arrow marker sits near its middle.
- **Northwest and north-centre:** A dark hole or cave mouth sits under a bush at the building's base.
- **West and south:** Grey-white boulders with moss, a brown rock outcrop, a dark conifer near the south-centre, and scattered small rocks.
- **East edge:** Olive shrubs and a tall dark bush labelled "brush" in cyan text.

**What looks wrong against the request:**
- The request says the western rooms should be moved next to the eastern room. The picture shows only one room, so I cannot see the relationship it describes.
- The roofed building (north-west) fits the request's "wn has a roof", but the rock-walled enclosure (north-east) looks like the cave that the request describes. It is unclear whether this is "1n" (no walls); the picture shows walls around the enclosure, so that does not match "no walls".
- Also seen: a floating rock ledge at the far north-east edge, and the flat ground plane has no visible walls or room borders.

**Likely target:** Shadowed Path (13421). Confidence is moderate for the room itself, because it is the only captured room. The rooms named in the request (1n, wn, the eastern room) are not in the context, so I cannot identify them or their ids.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. Shadowed Path 13421 and Before a Stone House 13420 left the Hall of Celebration instance, in the world west of 13423 at (334,-167) and (333,-167); the instance's front is 13420 north (A Crude Stone Shelter 13419 and all past it), its portal inside 13420's cell on the north side. Undo: drop the 13420/13421 lines and the space:hall-of-celebration line. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.
