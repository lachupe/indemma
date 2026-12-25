---
id: "MAPEDIT.1285"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a3723ff7ff55854835c0be7e32dca69f"
requested_at: "2026-11-28T01:02:32Z"
implementers: ["15ec4e1b-109f-4a15-bb32-a2f7369a0ae7", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-1285"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1285 — the exits up/down plate to the east of me is flickering. You can see part of the piece

## Request and captured context

```json
{
  "context": {
    "current_room": "14532",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14532"
  },
  "created_at": "2026-11-28T01:02:32Z",
  "description": "the exits up/down plate to the east of me is flickering. You can see part of the piece",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 212556,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 345.5,
      "looking_down_degrees": 47.6,
      "position": [
        4962.29,
        42.32,
        2205.36
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "a3723ff7ff55854835c0be7e32dca69f",
  "rooms": [
    {
      "authored": {
        "centre": [
          336,
          -172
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
          336,
          -172,
          5.73879098892212
        ]
      },
      "key": "mume:12078395",
      "map_id": "14532",
      "mmapper_cell": [
        336,
        -172,
        0
      ],
      "name": "A Wooded Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:02:38.957Z"
  }
}
```

## What the picture shows

**View:** The camera sits high above the ground, looking down at about 47.6° with a heading of 345.5° (almost north, a little west), so north is up in the picture. The player's figure stands near the centre-bottom. The viewed and current room is "A Wooded Ridge" (map id 14532), which fits the open grassland shown.

**What is drawn:**
- **Ground:** pale grey-green grassland with scattered grass tufts, covering most of the picture.
- **North / far:** a tall grey rock slab in the centre-north, boulders to its right, and olive shrubs on the left-north. Teal water fills the top-left and top-right corners, with tan cliffs at the top-right.
- **East / right:** a dark olive tree canopy on the right-north, and a large dark tree mass on the right edge. A tan cliff face with light edges runs down the right side.
- **East of the player, mid-ground:** a long, flat, dark brown slab (about x 900–1230, y 440–580). A jagged light cut-out sits on its left end. This is most likely the up/down plate in the request.
- **Near the player:** a small white arrow just east of the figure (about x 837, y 440).
- **West / left:** a dark cave-like opening under a rock overhang (about x 240–320, y 250–300). A dark shrub with a black void beneath sits at lower-left.

**What looks wrong against the request:**
- The east plate (dark brown slab, mid-right) appears partly drawn. Its left end has a light, jagged gap, consistent with the flicker the request describes. It should be a complete, stable flat plate.

**Also seen:**
- Small dark flat slabs with white arrows at the top-left (about x 110, y 185), top-centre (about x 468, y 115), and left edge (about x 90, y 455). These are exit markers.
- A dark slab at the lower-centre (about x 745, y 740) with no clear purpose.
- Black shadow voids under the lower-left bush and the left cave, which may be rendering artefacts.

**Likely target:** the east plate in room 14532, "A Wooded Ridge". Confidence is moderate. The picture does not show room boundaries, so I cannot confirm that the plate belongs to this room rather than a neighbour.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> still flickering

## Root cause (2026-12-02)

Covered by FIX.795.
Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1285.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Recheck 2026-12-15

The linked work is closed. Recheck this room against the original feedback before deciding if it needs another fix.

## Map-edit audit 2026-12-22

The plate this was about is no longer drawn in the current data: the way down from 14532 is a ground way. Close after a slow camera move shows no flicker (`slope-down:14532:orbit:90:0.6:26`). Owner until then: FEAT.272.

## Session 2026-12-23

Cause (from the baked ways record and the builder code, not seen in Godot): the ladder/rope way 14532 down is drawn by the lower room 14531; its level run (profile x 5391.3..5386.3, y 10.786..10.764 up to 11.8) is built as 'steps' and three treads lay with their top faces at the profile, i.e. in the ground's plane (e.g. top y 10.783 at x 5390.7, ground 10.783). Fix: every tread stands SurfaceRank TRACK (0.06) above the profile (src/runtime/rooms/ground_way_builder.gd steps()); 167 of 316 ways with a flight had level treads. Check added in tests/ways_ends_smoke.gd check_treads (not run). Branch claude/mapedit-1285-061806 @ dd62c3755a. Views: slope-down:14532:orbit:90:0.6:26 and ways 116915-17732, 113304-113305, 9203-9204. Still needs a slow camera move to prove no flicker.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 5cbfda863d, a tread on level land no longer lies in the land's plane. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
