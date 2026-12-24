---
id: "MAPEDIT.1349"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2215b9d7b9dec214603ee9a3f6883120"
requested_at: "2026-12-02T22:02:52Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "434835b80879e11a2364fa658b574e4ba2bc665bf72f07f5caf5a6a7f53fb048", "cameras": ["8437|6974.85:79.16:285.91:2.4:59.2"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-player.png", "<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-play-west.png", "<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the cave entrance is now an arched opening in the big grey north cliff wall of room 8437, and the rock pile that stood in the room's middle in the request picture is gone (8437-player, 8437-play-north, 8437-side-north, 8437-close, 8437-overview)."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1349 — move the entrance into the room to the north. Room to the north must be part of the much bigger clif

## Request and captured context

```json
{
  "context": {
    "current_room": "8437",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8437"
  },
  "created_at": "2026-12-02T22:02:52Z",
  "description": "move the entrance into the room to the north. Room to the north must be part of the much bigger cliff, mountain mass, like the rocks to the west are. And this entrance should be an opening on this big wall",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 132794,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 59.2,
      "position": [
        6974.85,
        79.16,
        285.91
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "2215b9d7b9dec214603ee9a3f6883120",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -51.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -51,
          7.05163049697876
        ]
      },
      "key": "mume:13034223",
      "map_id": "8437",
      "mmapper_cell": [
        462,
        -52,
        0
      ],
      "name": "Trail at a Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.379Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high and looks almost straight north (heading 2.4°), tilted about 59° down, so the north side of the map sits at the top of the picture. The viewed room is 8437, "Trail at a Cave" (map position 462, -52, 0). The small marker in the centre-bottom, near the bottom of the central boulder, is most likely the player's position, though this is a guess.

**2. What is drawn:**
- **Ground:** Tan sand and dirt form the trail, running east-west across the middle. Pale whitish patches (snow or frost) lie on it, and thin pale lines mark paths.
- **North:** Dark grey cliff and rock mass fills the top-left and top-centre. A flat sandy tongue reaches up to its face near the top centre, with no clear dark opening in the wall.
- **West (left):** Tall grey cliff faces with scattered boulders and a large rounded boulder at top left.
- **South (bottom):** Dark grey rock ridge with a dark green pool or water in the lower centre-left. Grey angular slabs stand near the bottom centre.
- **East (right):** Sandy ground with green patches, rocky clusters and boulders along the top right and middle right.
- **Props:** A large grey boulder sits on the trail in the centre. A small down-pointing arrow appears at right-middle, probably an exit marker.
- **Other:** A thin yellow diagonal line runs along the far right edge.

**3. What looks wrong against the request:**
- The request asks for the entrance to the north to become an opening in the big wall. The north side shows a continuous cliff face with no visible opening. The sandy tongue meets the cliff as open ground rather than a doorway. It should be a carved or dark opening in the rock. Guess: the entrance is currently drawn as flat ground, not a wall gap.
- **Also seen:** The grey angular slabs at the bottom centre look like floating or misplaced wall pieces. The arrow at right-middle stands in for an exit.

**4. Likely target:** Room 8437 "Trail at a Cave", fairly sure (about 80%), since it is the viewed and current room. The north entrance segment of the cliff in this room is the likely target (about 70%).

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1349.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Spec ready 2026-12-21 (mapedit/1221-animal-pen)

SPEC READY, not applied; two parts, both needed. (1) Spec tools/place_by_hand/mapedit_20261221_animal_pen.json: Trail at a Cave 8437 whole cell (462,-51), was the south half; the mouth then goes into the free cell (462,-50) instead of standing on the trail (baked: unlaid 'a walk across', drawn as a small rock). Needs --force (line of noc-shift-mapedit36). (2) Three land_hand.json summits, data only: LH.68 at 462,-49.2 height 66 radius 1.4 steep 270/1.2; LH.69 at 463.2,-49.0 height 76 radius 1.6 steep 270/1.35; LH.70 at 461.1,-49.3 height 56 radius 0.95: the wall, joined to the mountain north-east. Undo: drop the 8437 line, delete the three summits, bake. To prove by a bake: mouth_seats.json seats 8437:north (not unlaid) and the wall stands. Visual acceptance: pending.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-player.png
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1349/2026-12-24-8437-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
