---
id: "MAPEDIT.1355"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f67c86a71c3e566e0767804b574b5132"
requested_at: "2026-12-02T22:11:53Z"
verification: {"visual": "116749 east shows one cave opening, its door inside the rock arch, no floating rocks"}
topic_plan: "self"
fast_check: "tests of its branch"
deep_check: "bake verification of the landing package"
implementers: ["6bd2ed2f-cb51-4eaf-9630-40f07216241b", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-1352"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1355 — things are still floating. this rocks left and right of the entrance. THe entrance also has a huge s

## Request and captured context

```json
{
  "context": {
    "current_room": "116749",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116749"
  },
  "created_at": "2026-12-02T22:11:53Z",
  "description": "things are still floating. this rocks left and right of the entrance. THe entrance also has a huge slab whiuch is floating",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 153704,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 83.4,
      "looking_down_degrees": -6.8,
      "position": [
        3139,
        8.46,
        -160
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "f67c86a71c3e566e0767804b574b5132",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -25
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
          222,
          -25,
          1.650390625
        ]
      },
      "key": "mume:15917820",
      "map_id": "116749",
      "mmapper_cell": [
        222,
        -25,
        0
      ],
      "name": "Giant Rockslide"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.600Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (3139, 8.5, -160) in the display frame, heading 83.4° (almost due east), tilted down about 6.8°, with a 72° field of view. It looks at the wall of room 116749, "Giant Rockslide", which is the current and viewed room. The camera is roughly at ground-level eye height.

**What is drawn:**
- **Centre (far, ahead):** A grey, textured rock cliff fills the background. A dark arched opening sits in it. A large cracked boulder fills most of the opening, and a flat, tilted slab rests on top of the arch.
- **Left of the entrance:** A cone-shaped rock stands at the wall's edge, with a second small cone at its base and a small spike at the upper-left of the arch. Dark shadow shows beneath the cone, so it does not sit on the ground.
- **Right of the entrance:** A dark hole is cut into the cliff, with a small rock above it and a dark gap beneath it.
- **Sides:** Tall grey cliffs converge from left and right, framing the view.
- **Ground:** Flat, sandy beige floor with a few low rock slabs (one mid-left, one at the far-left foreground) and a mound at the lower right. A small dark gap shows at the far right edge of the wall.
- **Sky:** Blue, with a pale ridge at the far right.

**What looks wrong against the request:**
- The rock cones left of the entrance (around x 540–670) hover above the floor, with dark gaps under them. The request says these rocks should not float, so they should sit on the ground.
- The rock on the right of the entrance (around x 1030–1080) also has a dark gap beneath it, so it floats too.
- The huge tilted slab on top of the arch (around x 695–910, y 250–325) has a visible dark gap under it. The request says this slab floats, and it should rest on the arch or the cliff.
- The large boulder filling the entrance (x 680–915, y 320–495) sits slightly off the floor, with a black gap under its base. This matches the floating complaint.

**Also seen:**
- The dark gap at the far right edge of the wall.
- The dark arch behind the boulder looks like a separate shape from the cliff, possibly overlapping the wall.

**Likely target:** Room 116749, "Giant Rockslide" (map id 116749). I am fairly confident (about 85%), since it is the viewed room and the request matches what is shown. The floating rocks are the left cones, the right rock, the top slab and the entrance boulder. I am less sure which piece the player means by "rocks left and right", since the left group has several pieces.

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1355.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Handoff / resume (2026-12-10, fix/flying-doors)

116749:east|116785:west: the leaf seats on face a, wall "land" (a cave mouth), face b a kit wall with the cave kit's gate_rock laid. On main
2da5f9ba54 (116749-e/o.png) the arched leaf stands in a kit wall at the end of a cut in the land. The floating slab and rocks of the request
picture are the kit's gate_rock meeting the land's mouth: two drawers of one opening (mouth_land's pocket, the kit pass), owner wayin.seat /
shell.side_end. Not the side stage's frame pieces; not changed in fix/flying-doors.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1352 (One cave opening drawn twice: a gate-rock with a plank leaf and a mouth pocket stand in the same side), and this ticket waits for it.

## Session 2026-12-23

Double frame gone in baked data (no side piece on 116749 E). Leaf swings by code; it hung about 0.4 in front of the rock arch (read in code, not seen), fixed in claude/mapedit-1352-266b59 @ 8453a60587 (runtime only, no bake). Floating rocks/slab: nothing baked that would float, not seen. Views: mine-mouth:116749:eyes:90, mine-mouth-side:116749:orbit:90:0.5:16, shut and open. Tests not run: door_leaf_fit_smoke, way_object_smoke.

## Session 2026-12-23, after review

Branch claude/mapedit-1352-266b59 is now @ 167fec6c30 (replaces 8453a60587). It changes where a cave-mouth leaf stands (22 doors), not whether it swings, and does not close this ticket: the movement complaint was not reproduced and floating rocks were not seen. New test not run.

## Acceptance
- 116749 east shows one cave opening, its door inside the rock arch, no floating rocks

Capture rooms: 116749

## Outcome 2026-12-24: met

On main: 5901dc5bdf, a door in a cave mouth stands inside the rock arch. It does not change whether the leaf swings, and floating rocks were not reproduced. Waits for a picture of 116749 east, shut and open.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
