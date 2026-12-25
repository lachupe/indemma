---
id: "MAPEDIT.1257"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b32780f9339296d0b5dc3820e89af22e"
requested_at: "2026-11-28T00:22:00Z"
implementers: ["e04733e6-a1d2-4f62-a71f-4d4b3d2a3583", "mapedit-1257"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1257 — i guess the light of the lantern should be stronger, lighter

## Request and captured context

```json
{
  "context": {
    "current_room": "101448",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101448"
  },
  "created_at": "2026-11-28T00:22:00Z",
  "description": "i guess the light of the lantern should be stronger, lighter",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 55642,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 35.3,
      "looking_down_degrees": 25.6,
      "position": [
        5719.28,
        5.45,
        1112.09
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "b32780f9339296d0b5dc3820e89af22e",
  "rooms": [
    {
      "authored": {
        "centre": [
          384,
          -104
        ],
        "frame": "space:a-rough-hewn-tunnel",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-rough-hewn-tunnel",
        "position": [
          384,
          -104,
          0
        ]
      },
      "key": "mume:13505003",
      "map_id": "101448",
      "mmapper_cell": [
        384,
        -104,
        0
      ],
      "name": "A Domed Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:22:06.839Z"
  }
}
```

## What the picture shows

**View:** The camera looks northeast (heading 35.3°, between north and east) and tilts down about 25.6°, with a 40° field of view. The player's figure stands near the centre-bottom of the frame. The viewed room is 101448 "A Domed Chamber", which is also the current room. The camera position (x 5719, z 1112) is far from the room's position (384, -104), so the frame may be in a different coordinate scale. This is a guess.

**What is drawn:**
- **Figure:** A robed figure with orange-red hair stands on a teal ring marker at the centre-bottom. The ring marks the player's position.
- **Ground:** Rough, uneven brown rock floor. The area around the figure is lit by a small warm pool of light that fades quickly into near-black at the edges.
- **Far wall (north-east, ahead):** A tall curved rock wall running across the back, with pale speckles and a slightly lighter band near the top.
- **Right side (east/south-east):** A large dark stone block or trough, low and rectangular, sitting on the floor.
- **Back, left of centre (north-west):** A small grey-brown object, possibly a rock, stump or pillar, against the wall.
- **Left foreground (south-west):** A dark rocky ledge or drop, with a flat tan triangular patch.
- **Top:** Dark void above the wall edge.

**What looks wrong against the request:** The request asks for a stronger, lighter lantern glow. The light around the figure is faint and warm, and it falls off within about one body-length. No lantern object is clearly visible on the figure. The room is mostly in shadow, so the light radius looks too small.

**Also seen:** The flat tan triangle in the lower left and the faint grey square near the bottom centre look like stray or unlit geometry, possibly floor tiles or artifacts. The dark ledge at the lower left has a hard edge that may be a cliff or a rendering gap.

**Likely target:** Room 101448 "A Domed Chamber" (map id 101448, key mume:13505003). I am fairly confident, roughly 70%, because it is the only captured room and the figure is the player. The lantern light is the likely piece the request points at.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Same

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1257.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Recheck 2026-12-15

The linked work is closed. Recheck this room against the original feedback before deciding if it needs another fix.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1379 (The light the player carries is too weak under rock), and this ticket waits for it.

## Session 2026-12-23

Cause: the carried light under rock was too weak (LANTERN 0.6, falloff 0.55). FIX.1379 (fc492caffd, landed 00fee9da0f, in origin/main) already changed it to 1.1 with falloff 0.655 under rock; nothing further changed here. 101448 is baked look_sky=underground, so it takes these values. Computed direct light on the floor, old -> new: feet 0.41 -> 0.70 (x1.7), 3 body lengths 0.079 -> 0.121 (x1.52), 8 lengths x1.38; on screen the gain looks smaller (about x1.2-1.3 after gamma, an estimate). Floor at 3 lengths still gets about 17% of the light at the feet. Lantern colour unchanged. Not proven: how it looks; no picture taken. Waits for the user yes on view lantern:101448:orbit:0:0.7:18. No commit; branch claude/mapedit-1257-2f29cd @ 240a21927b.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
