---
id: "MAPEDIT.1346"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "200f12885a9560ee4d3871c3defb9b87"
requested_at: "2026-12-01T22:36:32Z"
closed: "2026-12-12"
---

# MAPEDIT.1346 — The door is a flying black square piece of unknown material. Rocks are too small. place them in THIS

## Request and captured context

```json
{
  "context": {
    "current_room": "14677",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14677"
  },
  "created_at": "2026-12-01T22:36:32Z",
  "description": "The door is a flying black square piece of unknown material. Rocks are too small. place them in THIS room and place a proper entrance to the north",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 169708,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 335.6,
      "looking_down_degrees": 27.2,
      "position": [
        5141.47,
        42.96,
        2174.54
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "200f12885a9560ee4d3871c3defb9b87",
  "rooms": [
    {
      "authored": {
        "centre": [
          347,
          -170.25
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
          347,
          -170,
          7.73777151107788
        ]
      },
      "key": "mume:11989873",
      "map_id": "14677",
      "mmapper_cell": [
        347,
        -170,
        0
      ],
      "name": "A Small Knoll"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:36:43.892Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-southeast of the scene and looks north-northwest (heading 335.6°, north is up), tilted about 27° down, at a fairly high vantage. The player stands near the centre of the picture on the sandy knoll, marked by a cyan ring. The viewed room is 14677, "A Small Knoll."

**What is drawn:**
- **Ground:** A pale beige-sand plateau fills the foreground and centre. It drops off at the left into dark teal water, a river or lake, with grey flat stepping-stone slabs crossing it toward the lower left.
- **North (far, behind the player):** A tall brown-grey cliff face rises across the top of the picture.
- **Black panel:** A flat, solid black square stands on the cliff face, right of centre, floating above the ground at about mid-cliff height. It has no frame or opening.
- **Floating slabs:** Two pale grey triangular/flat slabs hover on the cliff face, upper centre.
- **Boulders:** A large tan-brown rock sits just north of the player; a pale grey rock lies to its right; another grey rock stands left, and a large grey-green rock sits at the left edge of the knoll. A grey rock also sits right of centre, near a green shrub mass.
- **Props:** Green shrub mass to the right; tufts of grass at the bottom right; small bushes at the lower left and bottom centre; a small dark puddle in front of the player; a small white upward arrow on the ground to the right of the boulders.
- **Far right:** A tall cliff ridge with a faint path running down its face.

**What looks wrong against the request:**
- The black square panel (north-east of the player, on the cliff face at mid-height) is the "flying black square" the request says should be replaced by a proper northern entrance. It should be a doorway or opening set into the ground-level cliff base instead.
- The boulders near the player are small relative to the scene. The request says rocks are too small; they should be larger, placed in this room.
- Also seen: the two floating pale triangular slabs on the cliff face, and the small grey slab tucked behind the left boulder cluster.

**Likely target:** Room 14677 "A Small Knoll" (map id 14677). I am fairly sure about the room, since it is the viewed room. The black panel is the most probable target for the door fix. The boulders are probably the rocks.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.792: the door floating; this ticket is the rocks in this room and a proper entrance north. The request was REQ of the root-cause folder 2026-12-02.

## Handoff / resume (2026-12-10, fix/flying-doors)

Cause of "the door is a flying black square": bake/side_frame.py frame_pieces() laid a near-black 'recess' sheet (MOUTH_H tall, 0.08 thick) for
every framed entrance in a rock family; 14677:north|14679:south stands in a cliff_face course of loose rocks, so the sheet stood upright and
free before the cliff (seen edge-on in 14677-w.png). Fixed at the owner: no recess sheet is laid (the frame 'recess' keeps its cut, the
boulder leaf stands in the gap); rule tests/test_side_frame.py NothingUnheld, census tests/frame_pieces_ratchet.json (28 -> 0 after the
bake), facts face.wall forbid. Evidence: the hunt note doors-notes.md (storage, tmp, hunt); pictures <storage>/shots/flying-doors/now/ (main 2da5f9ba54).
Left: the ask's other parts (bigger rocks in THIS room, a proper entrance north) are a hand edit, not done; so no Fixes: trailer.
Needs the bake: 14677 north without the black sheet; lower tests/frame_pieces_ratchet.json to 0.

## Picture check 2026-12-11

Room 14677, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b5/MAPEDIT.1346/14677-player.png (one orbit view, laptop).

Verdict: retake. Player view shows rocks only, no north door. Need a view looking north at the entrance and the rocks in this room.

Missing view: Player view shows rocks only, no north door. Need a view looking north at the entrance and the rocks in this room.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Player view shows rocks only, no north door. Need a view looking north at the entrance and the rocks in this room.)
