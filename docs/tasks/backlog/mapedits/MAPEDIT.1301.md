---
id: "MAPEDIT.1301"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9c7b5a15f7e63a9de73d6f1f1acd5648"
requested_at: "2026-11-28T11:42:36Z"
landed: "c808784a56b8 2026-12-15"
asked_user: "2026-12-16 c808784a56b8 a1a93badeb227387 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1301 — we need a stone house model, smaller one, placed closer to the room border south

## Request and captured context

```json
{
  "context": {
    "current_room": "12861",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12861"
  },
  "created_at": "2026-11-28T11:42:36Z",
  "description": "we need a stone house model, smaller one, placed closer to the room border south",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 183138,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 288.4,
      "looking_down_degrees": 43.4,
      "position": [
        4693.88,
        43.75,
        2316.84
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "9c7b5a15f7e63a9de73d6f1f1acd5648",
  "rooms": [
    {
      "authored": {
        "centre": [
          317,
          -179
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
          317,
          -179,
          1.15404212474823
        ]
      },
      "key": "mume:8914264",
      "map_id": "12861",
      "mmapper_cell": [
        317,
        -179,
        0
      ],
      "name": "Overgrown Track"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:42:52.144Z"
  }
}
```

## What the picture shows

**View:** The camera looks west-northwest (heading 288.4°, about 18° north of west) from a high angle, pitched about 43° down. The viewed room is 12861 "Overgrown Track" (map id 12861), the only captured room. The picture's frame does not obviously match its display coordinates, so the room's exact tile is a guess.

**What is drawn:**
- **Ground:** Dry tan dirt with patches of green-grey grass in the upper and right areas. Pale straight roads or tracks cross the scene.
- **River:** A wide, dark grey-green river runs from top centre down to the lower right, with banks lined by round tan bushes and rocks.
- **Left of the river (west):** A walled compound of dark wooden palisade logs with a gate on its left wall. Inside are small dark box-like buildings, a tent-like shape, and a cone-shaped object.
- **Centre:** A large, semi-transparent brownish structure with a door-like opening and a round top, standing on open ground.
- **Top left:** A small wooden shack on a grey-green patch, with pale mist.
- **Right, far bank:** Dark grey stone wall segments, some broken, with a gap pattern and small grassy fields.
- **Props:** Scattered dark shrubs and small rocks throughout.

**What looks wrong against the request:** The request asks for a smaller stone house placed closer to the south room border. The central structure is semi-transparent and brownish, so it reads as a ghosted or placeholder model rather than a solid stone house. Its size and position relative to the south border cannot be confirmed from the picture alone. It sits in the middle of the open ground, not against an edge.

**Also seen:** Pale vertical light shafts and grey mist patches at the top and on the left and right edges. A dark rounded shape sits near the bottom centre of the open ground, and some right-bank walls appear broken or partly sunk.

**Likely target:** Room 12861 "Overgrown Track" (map id 12861). Confidence is moderate: the request concerns a house placement, and the translucent central structure is the most likely object, but I cannot confirm which element is the stone house.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still no model. Still default crap building

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1301.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Model plan (2026-12-11)

- Thing: `building:hut-small-stone-worn`
- Classification: NEW
- Place: map room 12861 Overgrown Track (Eregion moor by the Sirannon), the small stone dwelling 12853 to its south; sibling MAPEDIT.944
- Culture: Men of the hills (Dunlending-like, poor; not elven, not Dunedain)
- Tone: muted, worn, poor, lived-in but neglected
- Existing models checked: assets.py find (stone cottage, small house, hovel), houses-1123 pack, building:village-small-stone-riverside (a hamlet of five), houses_ruined_stone_cottage (roofless); FIX.797 lists this ticket as a model request where no installed piece fits; not checked in keep/
- Verdict: Nothing installed is a small whole stone hut. New row written; placement stays in FIX.797 (house record, chooser).
- Importance: P2

Waits on model: building:hut-small-stone-worn
