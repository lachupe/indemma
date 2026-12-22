---
id: "MAPEDIT.1302"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8fb2894e390db60fa406ec51b717a747"
requested_at: "2026-11-28T11:45:06Z"
landed: "9ea818bbe17c 2026-12-15"
asked_user: "2026-12-16 9ea818bbe17c 4e0c5b2beaa53d8d the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1466"
closed: "2026-12-18"
---

# MAPEDIT.1302 — the fireplace to the north is BROKEN. we need a proper model and no fire in it.

## Request and captured context

```json
{
  "context": {
    "current_room": "9188",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9188"
  },
  "created_at": "2026-11-28T11:45:06Z",
  "description": "the fireplace to the north is BROKEN. we need a proper model and no fire in it.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 259040,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 350.7,
      "looking_down_degrees": 24.4,
      "position": [
        7219.81,
        21.43,
        347.04
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "8fb2894e390db60fa406ec51b717a747",
  "rooms": [
    {
      "authored": {
        "centre": [
          477,
          -55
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
          477,
          -55,
          2.17900824546814
        ]
      },
      "key": "mume:13285196",
      "map_id": "9188",
      "mmapper_cell": [
        477,
        -55,
        0
      ],
      "name": "Ruined Cottage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:45:18.287Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 350.7°) from above and behind, tilted about 24° down with a 40° field of view. The player stands in the middle of the room, marked by a cyan selection ring. The viewed room is Ruined Cottage (map id 9188), which is also the current room. The camera position (7219, 21, 347) does not match the room's display position (477, -55, 2), so the camera may be placed differently from the room frame.

**What is drawn:**
- **Ground:** Pale grey-beige floor slabs inside the room. Grass tufts and small stones surround the room outside. Tall-grass patches cover the wider ground, and a flat olive-green plain lies beyond.
- **North (far side):** A long stone wall with a crenellated top and stone pillars at each end. A dark, recessed opening sits near the centre-right of the wall, with a small red glowing ember inside it. This is the fireplace. The wall collapses on the left into a jagged dark gap.
- **West (left):** A thick stone pillar and a partial wall stub. Props include a boulder stack, a sandbag-like pile, and a small dark stone post.
- **East (right):** A tall stone pillar. A dense leafy shrub and rocks sit beside it.
- **Middle/south:** A dark grate or hatch on the floor by the player. Translucent grey slabs and a lattice-like vertical panel run through the centre-front, so the floor and walls there look partly see-through.
- **Labels:** None visible.

**What looks wrong against the request:**
- The north fireplace (centre-right of the north wall, around the red glow) is a bare dark recess with a glowing red fire inside. The request asks for a proper fireplace model with no fire, so the opening needs a real hearth or mantle and the ember must be removed.

**Also seen:**
- Translucent floor and wall segments in the middle-front, and a semi-transparent lattice wall on the east side.
- The jagged black void where the north-west wall has collapsed.
- White boundary lines on the ground at the bottom and right edges.

**Likely target:** Ruined Cottage, 9188. Confidence is high, since it is the only captured room and the fireplace is on its north wall. Whether the fireplace is a room prop or a separate piece is a guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Not broken, still fire in it

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1302.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Model plan (2026-12-11)

- Thing: `prop:fireplace-ruined-broken`
- Classification: NEW
- Place: map room 9188 Ruined Cottage (the Northern Anduin Vale), north wall
- Culture: Men of the North (Northmen of the Anduin vale, rural stone)
- Tone: ruined, cold, abandoned, muted
- Existing models checked: assets.py find fireplace, hearth: single_hearth_stone (whole), bmh_dwarven_fireplace (grand, dwarven, no fire), next_hut_hearth_fire_pit; none is broken; the user says twice it still has fire (acceptance 2026-12-01)
- Verdict: No broken hearth model. New row written. The no-fire part is a rule (FIX.797 step 6: state broken draws no fire or glow), separate from the model.
- Importance: P2

Waits on model: prop:fireplace-ruined-broken

## Superseded 2026-12-17 by MAPEDIT.1466

A fresh request on the same room (MAPEDIT.1466, 2026-12-17) carries its ask; the page shows the new one only (FIX.791 step 6).
