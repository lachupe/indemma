---
id: "MAPEDIT.1251"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "82624f475b260ee246d5564f1a67db38"
requested_at: "2026-11-27T23:25:30Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1251 — in dungeons when looking far, the remove objects are enlightnerd. as if there would be sun coming in

## Request and captured context

```json
{
  "context": {
    "current_room": "97368",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97368"
  },
  "created_at": "2026-11-27T23:25:30Z",
  "description": "in dungeons when looking far, the remove objects are enlightnerd. as if there would be sun coming in. when coming closer, this sunny border moves away as well",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 22832,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 74.5,
      "looking_down_degrees": -4,
      "position": [
        -83,
        -3.46,
        96
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "82624f475b260ee246d5564f1a67db38",
  "rooms": [
    {
      "authored": {
        "centre": [
          21,
          -41
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          21,
          -41,
          -1
        ]
      },
      "key": "mume:1290001",
      "map_id": "97368",
      "mmapper_cell": [
        20,
        -38,
        0
      ],
      "name": "Dum Khazdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-27T23:25:43.353Z"
  }
}
```

## What the picture shows

**View:** Camera at display position (-83, -3.46, 96), heading 74.5° (roughly east-northeast), tilted 4° down, FOV 72°. The viewed and current room is Dum Khazdul (map id 97368), at display (21, -41, -1). The camera is about 100 units from the room in x and z, so the view is probably looking along a passage outside or toward the room's far side, not from inside it.

**What is drawn:**
- Ground: a large grid of pale, square-ish flagstones, dim brown-beige, running to the viewer and fading into darkness ahead.
- Left (north side, near the view): a rough stone wall of irregular brown blocks, lit moderately.
- Right (south side): a stacked wall of light, blocky masonry on the near right edge, with a darker wall receding behind it.
- Ceiling: dark slabs with an arched beam or lintel crossing overhead, curving down toward the far end.
- Far end: almost black, with a few dim grey box-like shapes (a low block and a taller slab) and a small glowing arrow-like marker near the left at ground level, probably an exit or direction indicator.
- Lighting: the near floor and walls are well lit, but the far half is nearly black with no gradual falloff.

**What looks wrong against the request:**
- The request asks that distant objects be lit as if sunlight came in, with a bright border that moves away when approaching. Here the opposite happens: the far area is simply dark, and no sunny patch or light shaft is visible. Light falls off by distance, but there is no sunlit region at the far end.
- Nothing in the far grey shapes appears brightened to a sun-lit state; they look like flat dark blocks.
- Also seen: the small arrow marker in the left distance is a floating label-like glyph; the grey slabs in the far centre have hard edges with no shading transition, which could be the rendering artefact the request describes.

**Likely target:** Dum Khazdul (97368), the viewed room. The picture shows a dungeon-style passage with stone walls, so the report most likely concerns this room's distant geometry. Confidence is moderate: the room is the only captured room, but its exact position relative to the camera is not clear from the context.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

**Coordinator note (2026-11-28):** the automatic reading above says the far end is "simply dark"; the picture shows otherwise. Past the lantern-lit stone, the far boxes and slabs carry a pale blue-grey sheen that the near walls do not: an outdoor tint reaching underground with distance (the distance fog or the sky light, FEAT.375 / FEAT.373 rows or the fog colour not switched to the cave look). Moving closer pushes the tinted band away, as the request says. Likely a render fix (fog/ambient colour under a roof), not a map edit. Duplicates 1758a9ad0e26 and ac307cb856d8 rejected.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Partially fixed. added new ticket with new screenshot. No ceiling missing kind of light, but some light still comes in in the far distance

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1251.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
