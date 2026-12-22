---
id: "MAPEDIT.1340"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6a79f808b576baa617e2e48a78ad01c7"
requested_at: "2026-12-01T21:50:21Z"
closed: "2026-12-16"
---

# MAPEDIT.1340 — this room could be moved east and take a whole room space

## Request and captured context

```json
{
  "context": {
    "current_room": "112027",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112027"
  },
  "created_at": "2026-12-01T21:50:21Z",
  "description": "this room could be moved east and take a whole room space",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 113110,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 5.2,
      "looking_down_degrees": 68.4,
      "position": [
        9184.07,
        75.82,
        666.52
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "6a79f808b576baa617e2e48a78ad01c7",
  "rooms": [
    {
      "authored": {
        "centre": [
          600.25,
          -75
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          600,
          -75,
          1.76418137550354
        ]
      },
      "key": "mume:8037931",
      "map_id": "112027",
      "mmapper_cell": [
        600,
        -75,
        0
      ],
      "name": "Bottom of a Chasm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:50:27.974Z"
  }
}
```

## What the picture shows

**View:** Looking down at about 68° from high above, heading roughly north (about 5°, so north is near the top of the picture). The camera centres on the viewed room, 112027 "Bottom of a Chasm", which sits in the middle of the frame.

**What is drawn:**
- **Ground:** Pale tan, dusty floor fills the central patch (roughly x 580–1000, y 370–520). Lighter sand continues to the left and bottom edges, with scattered pebbles.
- **Walls:** Dark grey, slab-like rock walls surround the floor. A band runs along the north side, a larger block sits on the east side, and a wall runs east–west along the south edge. Another wall stands west of the floor.
- **Stepped feature:** A dark, striped ramp or staircase runs north–south on the west side, around x 650–680, with two small white arrows on it (one at top pointing down, one at bottom pointing up).
- **Props:** Boulders, a few olive shrubs and a tree near the centre-west, a pale rock in the middle, and small figures or markers near the north-centre (around x 810, y 360).
- **Surroundings:** Green-olive trees fill the top-left, top-right and bottom-right corners. Open tan ground lies beyond the walls to the west and south.
- **Labels:** No readable text labels.

**What looks wrong against the request:**
The request asks for this room to move east so it takes a whole room space. In the picture, the viewed room's floor appears boxed in by the large dark east wall, and the floor seems to run under or into that block. The tan floor does not clearly show a full room-sized footprint.

**Also seen:**
- The two white arrows on the striped ramp, standing for exits, one pointing each way along a north–south line.
- Overlapping dark wall pieces at the north and east edges, and a cluster of wall fragments on the south-east.
- A small red marker near the top-right of the centre block (around x 928, y 190).

**Likely target:** Room 112027 "Bottom of a Chasm" is almost certainly the subject, since it is the viewed and current room. I am fairly confident (about 80%) about this. The east wall block is the most likely piece the request concerns. The ramp exits are a guess.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage note (2026-12-14, neon2)

Not a clean single-room edit; left open for its own ticket work:

- **2-room shape / `112028` clash:** `112026` occupies `x in [599.5, 600.0]` (`at [599.75, -75]`, `size [0.5, 1]`), and `112027` (`west -> 112026`) occupies `x in [600.0, 600.5]` (`at [600.25, -75]`, `size [0.5, 1]`). Growing `112027` east to a full `[1, 1]` cell while still meeting `112026` at `x = 600.0` requires `at [600.5, -75]` (`x in [600.0, 601.0]`), which half-overlaps room `112028` (`Crumbling Edge of a Chasm`, `DEATHTRAP`, `north -> 111686`) at MMapper cell `[601, -75]` (`x in [600.5, 601.5]`). `MapLayout.taken_by()` / `OpsClashes` does not filter out deathtraps, and `112028` owns a land core `[7689, 7694, 2049, 2054]` in `heights.json`. Making it clash-free requires also moving or shrinking `112028` (e.g., `[601.5, -75]` into empty `(602, -75)`, still meeting `111686` north along `[601.0, 601.5]`).
- **Hand tie & sibling ticket:** `112027` carries `side:112027.E` in `data/overlays/sides_hand.json` (`mapedit1137-1138-chasm-walls`, `FIX.798` Call C: `side_hand.faces_across()` uses integer cell coordinates to enforce `112028` +6.0 over `112027`), and sibling ticket `MAPEDIT.1341` (filed 54s later at `112027`) asks to rework the chasm walls and neighbour heights.
- **Spec ownership:** `112027` is currently owned by `tools/place_by_hand/hand_20261119_emyn_nu_fuin.json`; `tools/place_by_hand.py move` only changes `at`, not `size`.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: folded into MAPEDIT.1140 (one relayout ticket, FIX.791); the full-cell request for 112027 is carried there.

## After bake1300, 2026-12-22

drawn_ground_smoke, which was in doubt for 112028, passed in the gate of bake1300 (main 89cca6448a). Position and size stay.
