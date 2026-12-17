---
id: "MAPEDIT.1269"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "897aef9df7e4083d4bf690401f3956d5"
requested_at: "2026-11-28T00:38:45Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1269 — this frozen pool needs a way better texture or model

## Request and captured context

```json
{
  "context": {
    "current_room": "119310",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119310"
  },
  "created_at": "2026-11-28T00:38:45Z",
  "description": "this frozen pool needs a way better texture or model",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 55080,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 4.5,
      "looking_down_degrees": 23.5,
      "position": [
        5582.46,
        9.14,
        1670.36
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "897aef9df7e4083d4bf690401f3956d5",
  "rooms": [
    {
      "authored": {
        "centre": [
          375,
          -138
        ],
        "frame": "space:a-space-in-the-ancient-broken-road-1",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-space-in-the-ancient-broken-road-1",
        "position": [
          375,
          -138,
          0
        ]
      },
      "key": "mume:16634493",
      "map_id": "119310",
      "mmapper_cell": [
        375,
        -138,
        0
      ],
      "name": "Glacier Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:38:51.629Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks north (heading 4.5°, almost straight north, slightly east), tilted about 23.5° down, at height 9.1. The viewed room is Glacier Lake (map id 119310), and the player's marker (a cyan ring) stands near the middle of the room.

**What is drawn:**
- **Ground:** a flat, grey-brown stone floor forming a raised, rounded plateau. Its edges drop into olive-brown flat terrain.
- **Far (north):** a large mottled grey boulder cluster in the centre, a pale rounded boulder to its left, and a blue-grey crystal cluster to its right.
- **Left (west):** a big pale boulder with a tan wedge-shaped rock in front, plus a small grey-brown rock pile.
- **Right (east):** a tan, rust-coloured block of rock with a grey-green rock at its base, and jagged tan rock spires along the edge.
- **Near (south):** jagged rock spires along the front-left and front-right edges, a dark grey faceted slab at the bottom-left corner, and a dark grey boulder group left of centre.
- **Pool:** a flat, pale mint-white disc with a dark rim and about eight small pebbles around its edge. It sits right of centre, just in front of the east rocks, and is slightly north of the player.
- **Props:** a few small dark grey stones near the pool's left and a green-grey shrub on the left side.

**What looks wrong against the request:**
- The frozen pool (right of centre, mid-distance) is a flat, matte pale disc. It reads as a decal or plate lying on the floor, with no ice sheen, cracks, depth, or edge that looks like a frozen surface. This matches the request that it needs a better texture or model.

**Also seen:**
- The bottom-left grey slab and the jagged edge spires look like hard-cut faceted shapes that do not blend into the floor.
- The olive background is a flat plane beyond the plateau edge.

**Likely target:** Glacier Lake, map id 119310. I am highly confident, since it is the only room captured and it is the viewed room, and the pool is its most obvious frozen feature. The pool piece itself is the likely subject of the request.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Absolutely the same model same place

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1269.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Model plan (2026-12-11)

- Thing: `none (a pool surface material); related row prop:ice-blocks (requested)`
- Classification: NOT-A-MODEL
- Place: map room 119310 Glacier Lake (the Ancient Broken Road)
- Culture: neutral (a mountain glacier lake)
- Tone: cold, pale blue-grey, clear ice
- Existing models checked: assets.py find ice, frozen: mapedit_ice_mound (glacier ice mound, installed) and row prop:ice-blocks (requested, 4 variants); no pool or ice-sheet piece
- Verdict: NOT-A-MODEL: the pool is a flat disc, which is a water or ice surface texture and edge (water look), not a piece. The floating ice chunks of the words would be prop:ice-blocks, already wanted. For the coordinator: stays open as a texture ticket.
- Not a model request: no row; the ticket stays as it is.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.
