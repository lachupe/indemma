---
id: "MAPEDIT.1250"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f0131961e051011bfa6686939a353aa4"
requested_at: "2026-11-27T23:13:42Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1250 — east is broken. No wall, ground missing

## Request and captured context

```json
{
  "context": {
    "current_room": "117079",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117079"
  },
  "created_at": "2026-11-27T23:13:42Z",
  "description": "east is broken. No wall, ground missing",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 44440,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3481.07,
        14.26,
        1200.4
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "f0131961e051011bfa6686939a353aa4",
  "rooms": [
    {
      "authored": {
        "centre": [
          243.100006103516,
          -109
        ],
        "frame": "space:the-prancing-pony",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -109,
          0
        ]
      },
      "key": "mume:11103264",
      "map_id": "117079",
      "mmapper_cell": [
        244,
        -109,
        0
      ],
      "name": "Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-27T23:13:56.780Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0) from high above and behind the player, tilted about 46° down. The viewed room is Prancing Pony Inn (117079), and the player stands near the centre of its floor.

**What is drawn:**
- **Floor (centre):** Warm, lit wooden planks running across most of the frame. A cyan ring marks the player's position, with a small figure standing on it.
- **East (right of view):** The floor stops abruptly along a diagonal edge. Beyond it is flat dark-blue void with no ground, wall or edge trim. A thin wooden post or frame stands at the edge, roughly mid-right. Top right, a grey slab-like beam or wall piece hangs over the void. Lower right, a faded grey lattice structure looks like a separate building or scaffold, partly transparent.
- **West (left of view):** Tall stone and timber walls with a dark cobbled street or ground beyond. Their top edges sit above the floor.
- **North (top of view):** A timber-framed wall with wooden doors or shutters, two of them clearly drawn near the centre-top.
- **South (bottom of view):** The planks fade into translucent grey ghost shapes. A dark box sits low on the left. The bottom edge is cobbled ground.

**What looks wrong against the request:**
- The request says east has no wall and ground is missing. The picture agrees. On the east side of the Prancing Pony floor there is no wall, and the floor ends in open void. The ground should continue east or be closed by a wall with an exit there.
- The wooden post at the east edge (mid-right) may be a stray prop or a broken doorway piece. It is not clearly a wall.

**Also seen:**
- Grey slab overhead, top right, appears to float above the void.
- Translucent grey ghost shapes across the southern floor area, possibly overlapping walls or props.
- Faded lattice building lower right, apparently not connected to the room.

**Likely target:** Prancing Pony Inn (117079, key mume:11103264), the east edge of its floor. I'm fairly confident (about 80%) this is the room meant, since it is the only captured room and it is the one being viewed. The exact missing piece is the east wall and floor tile, which I'm less sure about (about 60%).

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> the east side now has a wooden wall with a door and clock (117079-side-east.png), but right behind it a flat blue-grey hole with blocky green edges still sits where ground should be (117079-close.png, 117079-play-east.png): ground still missing

Look at: room 117079, the patch beyond the east wall between it and the big roof

Pictures:
- <storage>/tmp/shots-s1128f/MAPEDIT.1250/117079-play-east.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1250/117079-side-east.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1250/117079-overview.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1250/117079-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Filed 2026-11-28 (68d930301); verified 2026-11-28 failed (4d5089725): east now a wooden wall with door and clock, but ground still missing behind it (flat blue-grey hole). Owner: cities (Bree, Prancing Pony). Table: docs/tasks/triage-stale-1130.md.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still totally broken.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1250.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
