---
id: "MAPEDIT.1317"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "791b4334e6da4df0e44b3a0161687d1b"
requested_at: "2026-11-29T12:10:46Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1317 — why are this walls used in thie internals of this city?

## Request and captured context

```json
{
  "context": {
    "current_room": "3926",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3926"
  },
  "created_at": "2026-11-29T12:10:46Z",
  "description": "why are this walls used in thie internals of this city?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 94670,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 357.9,
      "looking_down_degrees": 28.2,
      "position": [
        3116.58,
        9.03,
        -403.1
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "791b4334e6da4df0e44b3a0161687d1b",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.75,
          -9
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -9,
          0
        ]
      },
      "key": "mume:13131583",
      "map_id": "3926",
      "mmapper_cell": [
        221,
        -9,
        0
      ],
      "name": "The Crown of Arnor Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-29T12:10:54.473Z"
  }
}
```

## What the picture shows

**View:** The camera stands at height 9, looking north (heading 358°) and tilted about 28° down, with a 40° field of view. The viewed room is The Crown of Arnor Inn (map id 3926). The player's figure, ringed in cyan, stands in the middle of the inn's cobbled courtyard.

**What is drawn:**
- **Ground:** Pale tan cobblestones fill the inner courtyard. Darker grey-brown cobbles cover the open street to the north, west and east.
- **North (far):** A tall pale stone wall with a central arched doorway, dark inside. A rectangular pillar stands to its right. Further north, beyond the wall, a row of posts with lanterns and a dashed white line runs along the street.
- **East (right):** A low-walled section with a stone fireplace or hearth, a small wooden table or sign, and a pillar at the corner. A tall wall runs along the right edge.
- **West (left, near):** A tall pale wall with recessed panels and a dark square object near its base, possibly a barrel or crate (guess).
- **Figures:** An "Innkeeper" stands near the north doorway, and a "Woman" stands left of centre, in front of the player.

**What looks wrong against the request:** The request asks why these walls exist inside the city. The picture does not show a fault in them: they read as the inn's enclosing walls, separating the courtyard from the street. Nothing in the request asks for a change.

**Also seen:**
- Thin white dashed lines run across the street and the courtyard edge, possibly stray road markings or floor artefacts.
- The left wall meets the courtyard floor without a clear base, and the corner pillar on the right looks slightly detached.

**Likely target:** The Crown of Arnor Inn (3926), which is the viewed room. Confidence is moderate, since only one room was captured and the walls read as its boundary.

_Read at intake on 2026-11-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> same

## Root cause (2026-12-02)

Covered by FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1317.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 3926 "The Crown of Arnor Inn" (Fornost, CITY, data/map/rooms/003.txt) has exits only north (119803 Market Square) and east (102616 Dining Hall), so its west and south sides are closed and drawn as walls.
- Fornost reads Numenorean: data/overlays/place_culture.json gives 3926's space (fornost-erain) culture numenorean (43 of 181 rooms), and readings_materials.json gives roof stone, so the wall kit is Dunedain stone, the same stone as the city's curtain walls (docs/current/room-kinds.md, Curtain walls of a gem).
- The intake picture reads them as the inn's enclosing walls and shows no fault. Reply: they are there because those sides have no way through; the kit is the city's own stone.
- No new picture checked by me.
