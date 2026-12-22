---
id: "MAPEDIT.1307"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c46bdd26ea37c0b28201caa746c53d5e"
requested_at: "2026-11-28T11:55:37Z"
closed: "2026-12-02"
---

# MAPEDIT.1307 — move this room south, also take both northern rooms, squeeze them and move south to their parent roo

## Request and captured context

```json
{
  "context": {
    "current_room": "8546",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8546"
  },
  "created_at": "2026-11-28T11:55:37Z",
  "description": "move this room south, also take both northern rooms, squeeze them and move south to their parent room.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 197732,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.3,
      "looking_down_degrees": 71.3,
      "position": [
        6862.32,
        226.45,
        220.1
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "c46bdd26ea37c0b28201caa746c53d5e",
  "rooms": [
    {
      "authored": {
        "centre": [
          455,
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
          455,
          -45,
          19.2595100402832
        ]
      },
      "key": "mume:3549942",
      "map_id": "8546",
      "mmapper_cell": [
        455,
        -45,
        0
      ],
      "name": "On a Cliff"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:55:44.467Z"
  }
}
```

## What the picture shows

**1. View**
The camera looks almost straight down (about 71° below horizontal) with heading 359°, so north is up on the picture. It is high above the map (y ≈ 226). The viewed room is 8546 "On a Cliff", which is the only captured room. It is the highlighted tile near the centre-right of the picture.

**2. What is drawn**
- **Viewed room (centre, slightly right of middle):** a small rectangular tile with a brown wooden-plank floor, outlined in orange. A thin yellow line runs from its upper edge toward the top-right, probably a viewing or pointer line, not a wall or exit.
- **Around it:** grey and tan rocky ground with pale patches, with a dirt path running north-south just west of the tile and boulders scattered around it. Stone walls or ridges appear to the north and west, and a darker rock mass lies to the north-east.
- **East and north-east:** a large brown, streaked cliff face fills the top-right corner. Beyond it on the far right is green grass.
- **Far east and south-east:** flat sandy ground with faint grid-like paths.
- **Small dark square** near the lower-left corner, possibly a prop or marker.

Height cannot be judged from a near top-down view; the cliff reads as the raised area, not the tile itself.

**3. What looks wrong against the request**
- The request asks to move room 8546 south. The picture shows its tile at its current position only. Nothing shows a moved or pending position, so I cannot confirm the move from the image.
- The request names two northern rooms to take, squeeze and move south. Neither appears in the captured context or on the picture as a labelled room, so their location cannot be checked.
- Also seen: the orange tile is drawn over the rock ground without visible walls or exits, and the yellow line is a stray overlay line.

**4. Likely target**
- Room 8546 "On a Cliff" (map id 8546), highly likely to be the subject of the move. Confidence is high, since it is the only viewed and captured room.
- The two northern rooms and their parent room are not in the context. Their ids are unknown, so I cannot name them. Any guess would be a guess only.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/hand_20261128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Done. On a Cliff 8546 is one cell south, the south half of (455,-46). Its two northern rooms are squeezed into the same cell as quarter strips: On a Ridge 8549 over it, On the Edge 8548 at the north end, looking down on the stream (8553). Undo: drop the 8546, 8549 and 8548 lines.

## The user's answer (2026-11-29)

The user: "parent room is 8546, so squeeze two mentioned rooms and move them south to 8546. The deathtrap room does not need its own space."

The reading stands: On a Ridge 8549 and On the Edge 8548 are squeezed into On a Cliff 8546's cell (455,-46). The deathtrap 8547 (down from 8548) has no line in the spec and no place of its own: the game never draws a deathtrap (MapLayout.deathtrap(); the way into it is the deadly exit), the trial bake lists it among surface.json `deathtraps`, and it stamps no land (height_fine at its MMapper cell (454,-43) is the land's 75-79, not its floor). Nothing to change.

## The broken ground in 8546's cell and round 8550/8544 (diagnosis, 2026-11-29)

The user: the deathtrap room "used to be of a very complex shape, with lots of cracks and crevices so there was almost no place to stand"; on the
picture: "your last screenshot also shows a room with very weird structure". Read on the trial bake crack-1128j (no bake, no capture):

- Floors packed into one cell (455,-46): On a Cliff 8546 89.4 (south half), On a Ridge 8549 93.2 (4-unit strip), On the Edge 8548 95.6
  (4-unit strip), 6.2 up over 8 units; beside them 8550 84.8 (west), Pebbled Path 8536 75.7 (east), 8545 83.4 (south), the stream 8553 at
  48.9 (north). Land under the strips relative to their floors (height_fine): 8549 -27.3 at its west end and -26.3 at its east end (two
  4-unit holes, flat at 65.9/66.9: filled pits), 8548 -31.3 at its north-east corner, 8546 -22.5 at its north-east corner.
- What digs them is the land readings' faces, laid on the strips' short ends:
  - landform_groups.json crest body 313 (tools/land_crest.py, Ridges A): line [8548, 8549], 8549 a knife ridge (angle 74, half 0) with
    faces e, s, w from its words "the ground far below you on both sides"; the crest's rooms stand at their MMapper cells
    (land_crest.py:175 `at` [455,-43] and [455,-44]), not the hand layout's.
  - room_land.json.gz (lc-3) edges still name the MMapper neighbours: 8546 east "rock_step" face toward 8538 (moved away by MAPEDIT.1305),
    8549 east toward 8539, 8548 north/east toward 8542/8540, 8550 west "rock_step" toward 8551 (8550 moved one south by MAPEDIT.1308).
  - sides.json: 8548 east/west crevice (terrain), 8549 east/west cliff_face; the edge table pairs a wide side with one room only
    (src/shared/rooms/edge_ways.gd _make_closed(), the first room beside whose face is free), so 8546/8549/8548 east and 8549/8548 west
    are void edges ("nothing across") although 8536 and 8550 lie there.
- 8550/8544 (454,-46)/(454,-47) with 8562 (453,-46) and 8565 (453,-47): 8550 has -26.5/-21.9 at its north-east corner (beside 8549's
  west hole) and a face west toward its old neighbour 8551; 8544 rises 13 at its north edge (the cliff up to 8550, words: "the bottom
  of a big cliff"); 8565 rises 29 on its west edge (its own "wall" side). The floors there span 70.3-84.8: much of it is the
  map's own cliff (8544 "Bottom of a Cliff", 8550 "On a Cliff"), the holes are the stale and short-end faces above.

Class: the land readings that shape a room's sides (land_crest's crest faces, room_land's edge neighbours) are read at MMapper cells, so a
room the hand layout moves or squeezes keeps faces toward its old neighbours, and a knife ridge's faces land inside a strip's own cell.
Not fixed here: the fix is either the class (read those faces on the drawn layout, and keep a face off a side a room of the layout shares)
or a hand switch for these rooms (a `not_crest` list like `not_canyon`, plus hand floors for 8546/8549/8548 as low shelves); both need a
decision and a trial bake to see.

## Route B done (2026-11-29; the user chose B now, A after)

- `not_crest` in data/overlays/land_hand.json (NR.1 8549, NR.2 8548; the same row shape as `not_canyon`), read by bake/hand.py
  read_land_extras() and passed by tools/land_compile.py into tools/land_crest.py crests(): a listed room is no crest room, so the knife
  ridge's faces that dug the holes at the strips' ends are gone. The user's words: "lots of cracks and crevices so there was almost no place
  to stand".
- Hand floors (heights_hand.json `at`): HS.776 8546 at 89.5 (the main ledge), HS.777 8549 at 90.25, HS.778 8548 at 91.0 (low shelves, 0.75
  steps). 8550 stays 4.7 under 8546 across their walked side; 8545, 8536, the bridge, the river chain (HS.771-775) and LW.1 are untouched;
  8548's way down into the deathtrap 8547 stays its edge's drop.
- Left for route A (no hand knob reaches them): 8546's east "rock_step" face toward 8538 and 8550's west "rock_step" toward 8551, both
  room_land edge neighbours read at the MMapper cells.

Route A, the class fix, follows on its own branch: the land faces (land_crest's crest objects, room_land's edge neighbours) read on the
drawn layout instead of the MMapper cells, and a closed side that a room of the layout touches never left "nothing across" (the edge table
pairs a wide side with one room only, src/shared/rooms/edge_ways.gd _make_closed()).

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1307.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
