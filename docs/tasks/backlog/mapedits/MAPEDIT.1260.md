---
id: "MAPEDIT.1260"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "82f51062428b39d06825566ceb6afed8"
requested_at: "2026-11-28T00:26:14Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1260 — the arrow down disappeared below the rock, most of the time, because the exit from D did not reach o

## Request and captured context

```json
{
  "context": {
    "current_room": "118893",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118893"
  },
  "created_at": "2026-11-28T00:26:14Z",
  "description": "the arrow down disappeared below the rock, most of the time, because the exit from D did not reach out far enough up",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 49930,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 281.8,
      "looking_down_degrees": 28.2,
      "position": [
        5747.53,
        5.87,
        1441.48
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "82f51062428b39d06825566ceb6afed8",
  "rooms": [
    {
      "authored": {
        "centre": [
          384,
          -125
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          384,
          -125,
          -1
        ]
      },
      "key": "mume:10906842",
      "map_id": "118893",
      "mmapper_cell": [
        383,
        -123,
        0
      ],
      "name": "Above a Dark Pit"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:26:21.520Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (5748, 6, 1441) and looks west-northwest (heading 281.8°, north is up on the map), tilted 28° down. The viewed room is 118893, "Above a Dark Pit", which the picture most likely shows, though the captured context names no other room in view.

**What is drawn:**
- **Ground:** A broad brown-grey rock floor with a rough, mottled texture, lit faintly in the centre and darkening toward the edges. It fills the middle and lower part of the frame.
- **Walls:** Curved rock walls rise on the left (west and south-west side) and on the right (north-east side). The upper right is a dark, nearly black rock mass. A dark ceiling fills the top of the frame.
- **Openings:** A dark cavity sits in the left wall, near the middle-left of the frame. A pit or recess lies to the right of centre, toward the east side of the view, with its far edge at the same height as the floor.
- **Arrow:** A small white down arrow ("↓") floats over the pit opening. It sits at floor level, partly sunk into the dark recess, and its lower part is cut off by the rock lip.
- **Figure:** A small player figure stands on the floor near the centre, with a small yellow dot at its feet.
- **Labels:** "Tunnel Complex" is drawn in the upper-right area of the cave wall.
- **Background:** Flat grey background fills the top-left corner and a grey slab with no geometry fills the right side (around x 1180–1462, y 380–600).

**What looks wrong against the request:**
- The down arrow for the exit sits low inside the pit recess and is clipped by the rock edge. The request says it should be visible above the rock, so the arrow should be raised so it stands clear of the rock surface.

**Also seen:**
- The grey slab on the right and the flat grey background look like missing geometry or unrendered space.
- The dark cavity in the left wall may be an extra opening.

**Likely target:** Room 118893 "Above a Dark Pit" (map id 118893). I am fairly confident (around 70%) this is the room whose down-exit arrow is the problem. The request's "D" is not defined in the context, so I cannot confirm that it refers to this room.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): the down arrow of Above a Dark Pit 118893 sits in the rock of the pit to Dark Pit 118896, which is already stacked straight under it; no hand line moves an arrow or the shaft's top, so it needs a code fix to how a stacked cave way and its arrow are drawn, and a bake to check. Left open.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still exactly the same is happening

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1260.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Recheck 2026-12-15

The linked work is closed. Recheck this room against the original feedback before deciding if it needs another fix.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1381 (A cave's pit always goes in the corner, where its arrow is lost under the wall's rock), and this ticket waits for it.

## Session 2026-12-23

No change from this session: FIX.1381 covers this room (it quotes this ticket and 118893) and is held by Big Stabilization. Its 2026-12-22 correction and state: not reproduced on main bce1b9c746, the arrow is seen from all 24 camera turns (rays through cave_shell.bin), likely cured by 62a98e8a9e or 5d222460cd, not proven which. Left there: four pictures after a bake, then close. Not re-checked here; no branch, no commit. View: pit:118893:orbit:0:0.8:18

## Status 2026-12-23

Looked into today; it waits on FIX.1381 (a pit always in the corner).

## Outcome 2026-12-24: met

Not reproducible on main: the arrow in 118893 is seen from all 24 turns (FIX.1381). Needs a picture: 118893 down.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
