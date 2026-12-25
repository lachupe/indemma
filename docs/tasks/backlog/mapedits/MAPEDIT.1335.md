---
id: "MAPEDIT.1335"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "553498d634ba13a51d43e435c4d8af8d"
requested_at: "2026-12-01T21:14:23Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "e68d552e-e3dc-45c1-812c-64d79604dbf4", "mapedit-1335"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1335 — may be move this room next to the rooms with exit D into it and just lower it a little bit. Like pla

## Request and captured context

```json
{
  "context": {
    "current_room": "109292",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109292"
  },
  "created_at": "2026-12-01T21:14:23Z",
  "description": "may be move this room next to the rooms with exit D into it and just lower it a little bit. Like place it on the same storey, but a meter or two lower and open up the cave. Exit down will lead into the submerged cavern",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 5906,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 357.9,
      "looking_down_degrees": 37.5,
      "position": [
        7825.59,
        24.98,
        622.29
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "553498d634ba13a51d43e435c4d8af8d",
  "rooms": [
    {
      "authored": {
        "centre": [
          515,
          -71
        ],
        "frame": "space:entrance-to-a-tunnel",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:entrance-to-a-tunnel",
        "position": [
          515,
          -71,
          -2
        ]
      },
      "key": "mume:12182403",
      "map_id": "109292",
      "mmapper_cell": [
        514,
        -73,
        0
      ],
      "name": "Submerged Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:14:42.968Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about height 25, looking north (heading 358°) and tilted down about 37°. The viewed room is 109292, Submerged Cavern. The camera is looking into it from the south, so the far side is north.

**2. What is drawn:** The picture is very dark, and most of it is black silhouette.
- **Ground:** A dim, brownish lit floor fills the centre. It looks like a shallow bowl or pit.
- **Walls:** A pale, rough rim runs around the far (north) and side edges, and it reads as a stone wall or ceiling-like lip. Thin light streaks run along the left and right edges.
- **Near side (south):** The foreground is almost fully black, with no clear floor or openings visible.
- **Props and figures:** A small glowing figure stands near the lower-centre of the lit floor, probably a player or creature. A small spike-shaped object sits on the left, about midway up the view. A pale mark is near the lower right edge.
- **Labels:** None are visible.
- **Water, stairs, doors:** None are clearly visible. Water is not visible, so the "submerged" nature of the room cannot be confirmed from the image.

**3. What looks wrong against the request:** The request asks for the room to be lowered a meter or two and the cave opened up so that the down exit reads clearly. The picture shows a walled, closed-looking rim on the north and side edges, with no visible opening toward the neighbouring rooms that use exit D. That suggests the cave is still enclosed, which is the thing to open. Whether the floor is lowered relative to its neighbours cannot be judged from this dark image.
- Also seen: a dark, unlit foreground that hides the south edge; a stray spike on the left wall area; and possible thin floating edge lines along the sides. These are uncertain.

**4. Likely target:** The request most likely points at room 109292, Submerged Cavern (mmapper cell 514, -73, 0), and its walls and floor relative to the rooms that connect to it. Confidence is moderate for the room itself, since it is the viewed room and the only one in the context. Confidence is low for the exact wall or floor pieces, because the image is too dark to resolve them.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-12-21 (batch 1221): open, needs a bake change

Nothing changed. The layout is worked out: Submerged Cavern 109292 at (515,-71) storey -1 with elevation -2.0 in space:entrance-to-a-tunnel. That cell is free and touches both rooms with exit D: End of a Tunnel 109291 on its south, Underground Spring 109290 on its east. The height rule alone also gives 2.0 units (2 m) lower (solver run offline on the eight rooms). "Open up the cave" cannot be met by a hand line, by reading the code (not baked): bake/cave_shell/rooms.py build of the place skips a vertical edge before it marks the pair joined, so two rooms on one storey get a rock rib on their shared side, and tools/found_gd/ways/way_rules.gd side_passage() refuses a pair on one storey, so no passage is cut through that rib. Moving the room now would trade the present passage for closed rock. Needed: side_passage() to accept a pair on one storey with a floor step, or no rib for such a pair. 16 baked cave pairs stand this way today. Then add the 109292 line in a spec. The earlier line is in hand_20261119_mirkwood_west.json (MAPEDIT.1048). Visual acceptance: pending.

## Correction 2026-12-21

The count of baked cave pairs that stand side by side on one storey is 17, not 16.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1355 (Cave rooms on one storey with a floor step between them get a rock rib instead of an open passage), and this ticket waits for it.

## After bake1300, 2026-12-22

FIX.1355 and the bake of 13:00 are on main (89cca6448a). The edit itself is not started: 109292 to (515,-71), storey -1, elevation -2.0 in space:entrance-to-a-tunnel; 109291 to 109292 opens by the rule, 109290 to 109292 has no way back on the map and needs a hand side line. For a later bake.

## Session 2026-12-23

Cause: the hand line of MAPEDIT.1048 holds 109292 a storey under 109291, so rock lay between them; FIX.1355 (on main) opens a same-storey pair with a floor step, but nothing had moved the room. Change: spec tools/place_by_hand/hand_mapedit.1335_submerged_cavern.json (515,-71, storey -1, elevation -2.0), branch claude/mapedit-1335-40423d @ 48d57b417e. NOT APPLIED: the lead runs place_by_hand.py apply --force (Godot). Expected from the code, not baked: the side to 109291 opens with steps; the side to 109290 stays rock (its way down is one-way, and no hand line removes a rib: bake/cave_shell/rooms.py reads no boundaries). Views: submerged-cavern:109292:orbit:0:0.6:30

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 3b362d979e, 109292 beside the rooms that lead down to it. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
